--[[ FONTS
Положи свой .ttf в папку gamemode/fonts/ режима и впиши имя файла в ttf.
Или оставь ttf = "" и укажи family = имя шрифта, установленного в системе.
Все надписи режима (HUD, меню, подсказки) сядут на этот шрифт.]]

HS2_FONT_CFG = HS2_FONT_CFG or {
	ttf = "",
	-- HS2 Pangolin = Pangolin (SIL OFL 1.1, рукописный, полная кириллица А–Я/Ё) с выправленными
	-- вертикальными метриками: размер N даёт нормальные по высоте буквы на любом кегле.
	-- content/resource/fonts/HS2Pangolin-Regular.ttf, раздаётся через resource.AddFile в init.lua;
	-- лицензия — pangolin_ofl.txt в корне режима
	family = "HS2 Pangolin",
	large = 28,
	small = 20,
	score = 14,
	weight = 700
}