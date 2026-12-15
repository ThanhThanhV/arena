local UIDownload = class("UIDownload",UIBase)

function UIDownload:onInit()
	self.csbPath = "ccs/UIDownload.csb"
	self:createNode()
	g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_4.png",self)
	self.Panel_touch = g_seekWidgetByName(self,"Panel_touch",handler(self,self.hideUI))
	self.Button_download = g_seekWidgetByName(self,"Button_download",handler(self,self.openDownload))
end

function UIDownload:openDownload( ... )
	g_openDlgWithName("UIDownloadReward",DlgManager._tips)
	self:close()
end

function UIDownload:hideUI( ... )
	self:close()
end

return UIDownload