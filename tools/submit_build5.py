"""Single submission of the already assembled six-item Build 5 draft. No release."""
import json
import os
import runpy
import sys
import time
from pathlib import Path
from urllib.error import HTTPError
from urllib.request import Request
from uuid import UUID

audit = runpy.run_path(str(Path(__file__).with_name('asc_media.py')))
get, app, products = audit['api'], audit['APP'], audit['PRODUCTS']


def require(condition, label):
    if not condition:
        raise RuntimeError(label)


def inspect():
    version, locales = audit['verify']()
    attrs = version['attributes']
    require(app == '6851883701' and attrs['appStoreState'] == 'READY_FOR_REVIEW' and
            attrs['releaseType'] == 'MANUAL' and attrs['versionString'] == '1.0.0', 'Version mismatch')
    require(all(loc['attributes'].get(k) for loc in locales for k in ('description','supportUrl','keywords')), 'Listing incomplete')
    audit['markets']()
    require(audit['storefront'](None, locales, False), 'Storefront media incomplete')
    drafts = [item for item in get('/v1/apps/'+app+'/reviewSubmissions') if item['attributes']['state'] != 'COMPLETE']
    require(len(drafts) == 1 and drafts[0]['attributes']['platform'] == 'IOS' and
            drafts[0]['attributes']['state'] == 'READY_FOR_REVIEW', 'Unexpected submission state')
    identifier = drafts[0]['id']
    require(str(UUID(identifier)) == identifier.lower(), 'Unexpected identifier')
    path = '/v1/reviewSubmissions/'+identifier
    expected = {('appStoreVersions', version['id']): 'iOS'}
    for item, name in products.items():
        url = '/v2/inAppPurchases/'+item
        p = get(url)['attributes']
        require(p['productId'] == audit['BUNDLE']+'.'+name and p['state']=='READY_TO_SUBMIT','Unexpected product status')
        require(audit['state'](get(url+'/appStoreReviewScreenshot'))=='COMPLETE', 'Missing review image')
        pending = [v for v in get(url+'/versions') if v['attributes']['state']=='READY_FOR_REVIEW']
        require(len(pending)==1,'Check draft product')
        expected[('inAppPurchaseVersions',pending[0]['id'])] = name
    items = get(path+'/items?include=appStoreVersion,inAppPurchaseVersion')
    found = set()
    for row in items:
        links=row['relationships']
        refs=[links[k]['data'] for k in ('appStoreVersion','inAppPurchaseVersion') if links.get(k,{}).get('data')]
        require(len(refs)==1 and row['attributes']['state']!='REMOVED','Unexpected submission item')
        found.add((refs[0]['type'],refs[0]['id']))
    require(len(items)==6 and len(found)==6 and found==set(expected),'Review contents differ')
    require(get(path)['attributes']['state']=='READY_FOR_REVIEW','Draft changed')
    print('Verified one manual iOS draft, Build 5 and all five products. No release.',flush=True)
    return identifier,expected


def submit(identifier):
    path='/v1/reviewSubmissions/'+identifier
    body={'data':{'type':'reviewSubmissions','id':identifier,'attributes':{'submitted':True}}}
    req=Request(audit['ASC']+path,method='PATCH',data=json.dumps(body).encode(),
                headers={'Authorization':'Bearer '+audit['token'](),'Content-Type':'application/json'})
    # Exactly one write. Read the actual status even if the response is lost.
    try:
        with audit['client'].open(req,timeout=60) as reply:
            print('Apple review response', reply.status,flush=True)
    except HTTPError as err:
        print('Apple review error',err.code,[e.get('code') for e in json.load(err).get('errors',[])][:6],flush=True)
    except OSError:
        print('Review request interrupted, reading status only',flush=True)


def verify_result(identifier, expected):
    good = {'WAITING_FOR_REVIEW','IN_REVIEW','ACCEPTED','APPROVED','PENDING_DEVELOPER_RELEASE'}
    for n in range(7):
        if n: time.sleep(12)
        data=get('/v1/reviewSubmissions/'+identifier)['attributes']
        result={}
        for (resource, key), label in expected.items():
            attrs=get('/v1/'+resource+'/'+key)['attributes']
            if label=='iOS':
                require(attrs['releaseType']=='MANUAL', 'Verify release type')
                result[label]=attrs['appStoreState']
            else:
                result[label]=attrs['state']
        print('Review status',data['state'],'submittedDate',data.get('submittedDate'),'MANUAL',result,flush=True)
        if data['state'] in good and all(v in good for v in result.values()):
            print('Apple confirmed the app and five products.',flush=True)
            return
    raise RuntimeError('No confirmation for all items. Read the current status before any further action.')


if __name__=='__main__':
    try:
        require(os.getenv('GITHUB_REPOSITORY')=='ilker-Akbal/FIRIN_SIMULATOR' and
                os.getenv('GITHUB_REF')=='refs/heads/release/1.0.0-rc2' and
                os.getenv('GITHUB_RUN_ATTEMPT')=='1','Not the release job')
        identifier,expected=inspect()
        submit(identifier)
        verify_result(identifier,expected)
    except Exception as error:
        print('Stopped',type(error).__name__,str(error) if type(error)==RuntimeError else '')
        sys.exit(1)
