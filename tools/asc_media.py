"""Firin iOS 1.0.0. Check distribution and prepare the Build 5 review draft.
The draft can be assembled but never sent, published, cancelled or deleted here.
"""
import base64
import hashlib
import json
import os
from pathlib import Path
import ssl
import sys
import time
from urllib.error import HTTPError
from urllib.parse import urlparse
from urllib.request import HTTPRedirectHandler, HTTPSHandler, Request, build_opener

APP = '6851883701'
BUNDLE = 'com.firinsimulator.bakery'
ASC = 'https://api.appstoreconnect.apple.com'
PRODUCTS = {'6852543062': 'coins_150', '6852543008': 'coins_500', '6852543069': 'coins_1200',
            '6851885257': 'remove_banners', '6851900716': 'neighborhood_orders'}
SCREENS = ('bakery', 'menu', 'plan', 'order')
DISPLAYS = {'iphone': 'APP_IPHONE_67', 'ipad': 'APP_IPAD_PRO_3GEN_129'}
LANG = {'tr': 'tr','en-US': 'en'}
EXCLUDED = set(("AUT BEL BGR HRV CYP CZE DNK EST FIN FRA DEU GRC HUN IRL ITA LVA LTU LUX "
                "MLT NLD POL PRT ROU SVK SVN ESP SWE CHN VNM JPN TWN IDN BRA").split())


class NoRedirect(HTTPRedirectHandler):
    def redirect_request(self, *args, **kwargs):
        return None


client = build_opener(NoRedirect, HTTPSHandler(context=ssl.create_default_context()))


def token():
    from cryptography.hazmat.primitives import hashes, serialization
    from cryptography.hazmat.primitives.asymmetric import ec, utils
    def encode(x):
        return base64.urlsafe_b64encode(x).rstrip(b'=')
    def part(obj):
        return encode(json.dumps(obj, separators=(',', ':')).encode())
    key = serialization.load_pem_private_key(base64.b64decode(os.environ['ASC_KEY_BASE64']), password=None)
    now = int(time.time())
    signing_input = part(dict(alg="ES256", kid=os.environ["ASC_KEY_ID"], typ="JWT")) + b'.' + part(
        dict(iss=os.environ["ASC_ISSUER_ID"], iat=now-10, exp=now+600, aud="appstoreconnect-v1"))
    sig = key.sign(signing_input, ec.ECDSA(hashes.SHA256()))
    return (signing_input + b'.' + encode(b''.join(i.to_bytes(32, "big") for i in utils.decode_dss_signature(sig)))).decode()


def api(path, method='GET', data=None, missing=False):
    assert path.startswith('/v1/') or path.startswith('/v2/')
    if method=='PATCH' and not path.startswith(('/v1/appScreenshots/','/v1/inAppPurchaseAppStoreReviewScreenshots/')):
        raise RuntimeError('Only asset uploads can be committed')
    req = Request(ASC + path, data=None if data is None else json.dumps({"data":data}).encode(),
                  method=method, headers={"Authorization":"Bearer "+token(), "Content-Type":"application/json"})
    for n in range(4):
        try:
            with client.open(req,timeout=45) as reply:
                return json.load(reply)['data']
        except HTTPError as e:
            if missing and e.code == 404: return None
            if method == 'GET' and n < 3 and e.code in (429,500,502,503,504):
                time.sleep(4+n*5)
                continue
            print(method,path.split('?')[0],e.code)
            try:
                for error in json.load(e)['errors'][:3]:
                    message=str(error.get('detail','')).lower()
                    print(error.get('code'),str(error.get('source',{}))[:100],
                          [s for s in ('privacy','data use','age rating','tax','localization','contact','in-app purchase',
                                       'screenshot','required','draft','version','app review','agreement') if s in message])
                    for child in (error.get('meta') or {}).get('associatedErrors',{}).values():
                        if isinstance(child,list):
                            print([c.get('code') for c in child if isinstance(c,dict)][:8])
            except (ValueError,KeyError): pass
            raise RuntimeError('Apple metadata request failed') from None


def reserve(resource, attrs, key, parent):
    body = {"type":resource,"attributes":attrs,"relationships":{key:{"data":{"type":parent["type"],"id":parent["id"]}}}}
    return api('/v1/'+resource,'POST',body)


def state(obj):
    return obj['attributes']['assetDeliveryState']['state']


def upload(resource, key, parent, path, old):
    raw = path.read_bytes()
    checksum = hashlib.md5(raw,usedforsecurity=False).hexdigest()  # App Store asset transport checksum
    if old:
        if state(old)=='COMPLETE' and old['attributes'].get('sourceFileChecksum')==checksum:
            print('Already complete',path.name)
            return
        if old['attributes']['fileName']!=path.name or state(old) not in ['AWAITING_UPLOAD','UPLOAD_COMPLETE','PROCESSING']:
            raise RuntimeError('Existing asset differs. No overwrite.')
        obj = old
    else:
        obj = reserve(resource,{'fileName':path.name,'fileSize':len(raw)},key,parent)
    dest = '/v1/'+resource+'/'+obj['id']
    if state(obj)=='AWAITING_UPLOAD':
        ops = obj['attributes']['uploadOperations']
        cursor = 0
        for op in sorted(ops,key=lambda x:x['offset']):
            url = urlparse(op['url'])
            if url.scheme!='https' or not url.hostname.endswith(('.apple.com','.icloud.com')) or op['method']!='PUT':
                raise RuntimeError('Unexpected upload destination')
            if op['offset']!=cursor: raise RuntimeError('Invalid upload range')
            headers = {h['name']:h['value'] for h in op['requestHeaders']}
            if any(k.lower() in ('authorization','cookie','host') for k in headers):
                raise RuntimeError('Unexpected transport header')
            chunk = raw[cursor:cursor+op['length']]
            with client.open(Request(op['url'],data=chunk,headers=headers,method='PUT'),timeout=90) as r:
                if r.status//100!=2: raise RuntimeError('Failed asset upload')
            cursor+=len(chunk)
        if cursor!=len(raw): raise RuntimeError('Missing bytes')
        api(dest,'PATCH',{'type':resource,'id':obj['id'],'attributes':{'uploaded':True,'sourceFileChecksum':checksum}})
    for n in range(60):
        obj=api(dest)
        if state(obj)=='COMPLETE':
            print('COMPLETE',path.name,flush=True)
            return
        if state(obj)=='FAILED':
            errors = obj['attributes']['assetDeliveryState'].get('errors') or []
            print('Asset rejected',path.name,[e.get('code') for e in errors])
            break
        time.sleep(3)
    raise RuntimeError('Apple asset delivery incomplete')


def markets():
    app=api('/v1/apps/'+APP+'/appAvailabilityV2')
    if app['attributes']['availableInNewTerritories'] is not False:
        raise RuntimeError('Unexpected automatic availability')
    rows=api('/v2/appAvailabilities/'+app['id']+'/territoryAvailabilities?include=territory&limit=200')
    country={r['relationships']['territory']['data']['id']:r['attributes'] for r in rows}
    selected={k for k,v in country.items() if v['available']}
    excluded=set(country)-selected
    statuses=sorted({s for k in selected for s in country[k].get('contentStatuses') or []})
    print('Storefronts',len(selected),'excluded',sorted(excluded),'new markets off',statuses,flush=True)
    if len(selected)!=142 or excluded!=EXCLUDED:
        raise RuntimeError('Check the application territory selection')
    for product,suffix in PRODUCTS.items():
        p=api('/v2/inAppPurchases/'+product+'/inAppPurchaseAvailability')
        rows=api('/v1/inAppPurchaseAvailabilities/'+p['id']+'/availableTerritories?limit=200')
        match={x['id'] for x in rows} == selected
        automatic=p['attributes']['availableInNewTerritories']
        print(suffix,'markets',len(rows),'match',match,'automatic',automatic,flush=True)
        if not match or automatic is not False:
            raise RuntimeError('Check product territory selection')


def verify():
    app=api('/v1/apps/'+APP)['attributes']
    if app['bundleId']!=BUNDLE: raise RuntimeError('Wrong bundle')
    print('Content rights',app.get('contentRightsDeclaration'))
    versions=api('/v1/apps/'+APP+'/appStoreVersions?filter%5Bplatform%5D=IOS&filter%5BversionString%5D=1.0.0')
    if len(versions)!=1: raise RuntimeError('Unexpected app versions')
    a=versions[0]['attributes']
    print('iOS',a['versionString'],a.get('appStoreState'),a['releaseType'])
    if a['releaseType']!='MANUAL' or a['appStoreState'] not in ('PREPARE_FOR_SUBMISSION','READY_FOR_REVIEW'):
        raise RuntimeError('Only the manual draft may be updated')
    build=api('/v1/appStoreVersions/'+versions[0]['id']+'/build')
    if build['id']!='de0f586a-007f-4a6b-a2bc-b3b8f4798d82' or build['attributes']['version']!='5' or build['attributes']['processingState']!='VALID':
        raise RuntimeError('Expected the valid App Store build 5')
    print('Selected build 5 VALID',flush=True)
    detail=api('/v1/appStoreVersions/'+versions[0]['id']+'/appStoreReviewDetail')['attributes']
    # Never log private reviewer contact information, even on a missing field.
    contact=all(detail.get(k) for k in ('contactFirstName','contactLastName','contactPhone','contactEmail'))
    print('Review contact complete',contact,'sign in required',detail.get('demoAccountRequired'),
          'notes present',bool(detail.get('notes')),'copyright present',bool(a.get('copyright')))
    locales = api('/v1/appStoreVersions/'+versions[0]['id']+'/appStoreVersionLocalizations')
    if {l['attributes']['locale'] for l in locales}!=set(LANG): raise RuntimeError('Verify localizations')
    for loc in locales:
        values=loc['attributes']
        required=('description','supportUrl','keywords')
        print('Listing',values['locale'],'missing',[key for key in required if not values.get(key)])
    return versions[0],locales


def products(root,write):
    for product,suffix in PRODUCTS.items():
        url = '/v2/inAppPurchases/'+product
        p=api(url)
        if p['attributes']['productId']!=BUNDLE+'.'+suffix: raise RuntimeError('Unexpected product')
        old=api(url+'/appStoreReviewScreenshot',missing=True)
        print(suffix,p['attributes']['state'],state(old) if old else 'no screenshot',flush=True)
        if not write or (old and state(old)=='COMPLETE'): continue
        screen='coins' if suffix.startswith('coins_') else 'store'
        upload('inAppPurchaseAppStoreReviewScreenshots','inAppPurchaseV2',p,root/f'iphone-ios-en-{screen}.png',old)


def storefront(root,locales,write):
    ready=True
    for loc in locales:
        lang=LANG[loc['attributes']['locale']]
        sets=api('/v1/appStoreVersionLocalizations/'+loc['id']+'/appScreenshotSets')
        for device,display in DISPLAYS.items():
            current=next((v for v in sets if v['attributes']['screenshotDisplayType']==display),None)
            if not current and write:
                current=reserve('appScreenshotSets',{'screenshotDisplayType':display},'appStoreVersionLocalization',loc)
            items=api('/v1/appScreenshotSets/'+current['id']+'/appScreenshots') if current else []
            print(lang,device,len(items),'existing',sum(state(item)=='COMPLETE' for item in items),'ready',flush=True)
            ready &= len(items)==len(SCREENS) and all(state(item)=='COMPLETE' for item in items)
            if not write: continue
            files=[root/f'{device}-ios-{lang}-{scene}.png' for scene in SCREENS]
            if {v['attributes']['fileName'] for v in items} - {f.name for f in files}:
                raise RuntimeError('Other screenshots exist, review before adding')
            for path in files:
                old=next((v for v in items if v['attributes']['fileName']==path.name),None)
                upload('appScreenshots','appScreenshotSet',current,path,old)
    return ready


def review_draft(version,write=False):
    # The item relation is to the draft version, not the numeric IAP identifier.
    targets={}
    for product,suffix in PRODUCTS.items():
        versions=api('/v2/inAppPurchases/'+product+'/versions')
        pending=[v for v in versions if v['attributes']['state'] in ('PREPARE_FOR_SUBMISSION','READY_FOR_REVIEW')]
        if len(pending)!=1:
            raise RuntimeError('Verify draft version for '+suffix)
        print('Draft product',suffix,pending[0]['attributes']['state'],flush=True)
        targets[('inAppPurchaseVersions',pending[0]['id'])]=suffix
    targets[('appStoreVersions',version['id'])]='iOS 1.0.0 (5)'

    requests=api('/v1/apps/'+APP+'/reviewSubmissions')
    active=[s for s in requests if s['attributes']['state']!='COMPLETE']
    if active:
        if len(active)!=1 or active[0]['attributes']['platform']!='IOS' or active[0]['attributes']['state']!='READY_FOR_REVIEW':
            raise RuntimeError('An unexpected submission exists')
        draft=active[0]
    else:
        if not write:
            print('No open review draft')
            return
        draft=reserve('reviewSubmissions',{'platform':'IOS'},'app',{'type':'apps','id':APP})
    draft_path='/v1/reviewSubmissions/'+draft['id']
    if draft['attributes']['state']!='READY_FOR_REVIEW':
        raise RuntimeError('Not an editable review draft')
    def contents():
        items=api(draft_path+'/items?include=appStoreVersion,inAppPurchaseVersion')
        result=set()
        for item in items:
            if item['attributes']['state']=='REMOVED': continue
            links=item['relationships']
            entry=next((links.get(k,{}).get('data') for k in ('appStoreVersion','inAppPurchaseVersion')
                        if links.get(k,{}).get('data')),None)
            if not entry or (entry['type'],entry['id']) not in targets:
                raise RuntimeError('Unexpected item in draft')
            result.add((entry['type'],entry['id']))
        return result
    before=contents()
    print('Review draft',draft['attributes']['state'],'items',len(before),'of',len(targets),
          'missing',[label for key,label in targets.items() if key not in before],flush=True)
    if not write: return
    for target,label in targets.items():
        if target in before: continue
        kind,item_id=target
        print('Adding to draft',label,flush=True)
        links={'reviewSubmission':{'data':{'type':'reviewSubmissions','id':draft['id']}},
               kind[:-1]:{'data':{'type':kind,'id':item_id}}}
        api('/v1/reviewSubmissionItems','POST',{'type':'reviewSubmissionItems','relationships':links})
    for _ in range(7):
        present=contents()
        if present==set(targets): break
        time.sleep(4)
    if present!=set(targets):
        raise RuntimeError('Review draft incomplete')
    print('Review draft verified',len(present),api(draft_path)['attributes']['state'],flush=True)


def prepare(src,dest):
    # Lossless encoding only. Never resize, composite or use screenshots with a QA overlay.
    from PIL import Image
    dest.mkdir(exist_ok=True)
    for device in DISPLAYS:
        for lang in LANG.values():
            screens = list(SCREENS)
            if device=='iphone' and lang=='en': screens.extend(['coins','store'])
            for scene in screens:
                name=f'{device}-ios-{lang}-{scene}.png'
                with Image.open(src/name) as image:
                    sizes = [(2868,1320),(2796,1290)] if device=='iphone' else [(2752,2064),(2732,2048)]
                    if image.format!='PNG' or image.size not in sizes or image.mode not in ('RGB','RGBA'):
                        raise RuntimeError(f'Unexpected capture {name} {image.size}')
                    if image.mode=='RGBA' and image.getchannel('A').getextrema()!=(255,255):
                        raise RuntimeError('Transparency in capture')
                    image.convert('RGB').save(dest/name,'PNG')


if __name__=='__main__':
    mode=sys.argv[1]
    root=Path('media')
    if mode=='prepare':
        prepare(Path('captures'),root)
    elif mode in ('inspect','upload','assemble'):
        try:
            version,locales=verify()
            markets()
            products(root, mode=='upload')
            ready=storefront(root, locales, mode=='upload')
            if mode=='assemble':
                if not ready: raise RuntimeError('Storefront media incomplete')
                review_draft(version,True)
            elif mode=='inspect' and ready:
                review_draft(version)
            if mode=='upload':
                products(root,False)
                storefront(root,locales,False)
        except HTTPError as err:
            raise SystemExit('Upload status '+str(err.code)) from None
        except Exception as err:
            # Never log signed upload URLs, Apple keys or HTTP headers.
            print('Stopped',type(err).__name__,str(err) if type(err)==RuntimeError else '')
            raise SystemExit(1) from None
    else: raise SystemExit('Unknown mode')
