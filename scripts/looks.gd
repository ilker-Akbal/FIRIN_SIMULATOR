extends RefCounted
## Stable save IDs and the decorative vertex colours used by the shop and preview.
const DEFAULT := "sunshine"
const PRICE := 240
const CATALOG := {
	"sunshine": {
		"tr":"Günışığı", "en":"Sunshine", "price":0,
		"stripe":Color("ec6444"), "canvas":Color("fff5dc"),
		"boards":Color("237e78"), "rail":Color("12545a"), "cap":Color("e79547"),
		"frame":Color("84432c"), "bars":Color("fff5dc"), "sill":Color("bd6936"), "ledge":Color("ffc477"),
		"pot":Color("c14b37"), "rim":Color("ec6444"), "band":Color("ffeab4")
	},
	"sage": {
		"tr":"Adaçayı", "en":"Sage", "price":PRICE,
		"stripe":Color("659452"), "canvas":Color("fff1cf"),
		"boards":Color("769956"), "rail":Color("395939"), "cap":Color("92ae65"),
		"frame":Color("426044"), "bars":Color("99bc77"), "sill":Color("536d40"), "ledge":Color("cedb96"),
		"pot":Color("b8633d"), "rim":Color("597d46"), "band":Color("ffdea6")
	},
	"blue_tile": {
		"tr":"Mavi Çini", "en":"Blue Tile", "price":PRICE,
		"stripe":Color("315fbe"), "canvas":Color("fff4d7"),
		"boards":Color("3468b2"), "rail":Color("233f7b"), "cap":Color("508bd0"),
		"frame":Color("244c8e"), "bars":Color("77b5df"), "sill":Color("294f9b"), "ledge":Color("aedbf3"),
		"pot":Color("2552a1"), "rim":Color("4b8bd4"), "band":Color("fff4db")
	}
}
