local _, addon = ...

local PixelPerfectLib = LibStub("MichsPixelPerfectLib-2.0")
addon.PixelPerfectLiveScaler = PixelPerfectLib:CreateScaler()
addon.PixelPerfectPreviewScaler = PixelPerfectLib:CreateScaler()

addon.OptionsUI = LibStub("MichsOptionsUILib-1.0"):CreateInstance({
	addonName = "Michs_RaidFrames",
	title = "Mich's Raid Frames",
})
