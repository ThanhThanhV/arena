local UIDownloadReward = class("UIDownloadReward",UIBase)

function UIDownloadReward:onInit()
	self.csbPath = "ccs/UIDownloadReward.csb"
	self:createNode()
	g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_4.png",self)
	local Panel_touch = g_seekWidgetByName(self._root, 'Panel_touch',handler(self,self.close))
	self.Button_get = g_seekWidgetByName(self._root,"Button_get",handler(self,self.getReward))
	self.LoadingBar_download = g_seekWidgetByName(self._root,"LoadingBar_download")
	self.LoadingBar_download:setPercent(0)
	self.Text_downnum = g_seekWidgetByName(self._root,"Text_downnum")
	self.Text_downnum = g_createRichLabelByCopy(self.Text_downnum,"",OUTLINE_FLAG)
	self.Text_downnum:setString(string.format(g_getStrById(2878),0,0,0))	
	self.ListView_item = g_seekWidgetByName(self._root,"ListView_item")
	local u_Reward = g_tab("TAB_Download",1,"u_Reward")
	self.Panel_item = g_seekWidgetByName(self._root,"Panel_item")
	for i,v in ipairs(u_Reward) do
		local nitem = G_ItemAll:icon({configid = v[1],netData = {count = v[2]}})
		local Panel_item = self.Panel_item:clone()
		Panel_item:addChild(nitem)
		self.ListView_item:pushBackCustomItem(Panel_item)
	end
	g_dowload_small_pack()
	g_gray(self.Button_get)
	if g_dowload_small_net_data and #g_dowload_small_net_data.downurls and GameUserDefault.getString("is_compressed"..#g_dowload_small_net_data.downurls) == "ok" then
		if not g_is_commpress_over then
    		self.LoadingBar_download:setPercent(99.9)	
    	end
    	self.Text_downnum:setString(string.format(g_getStrById(2878),99.9,#g_dowload_small_net_data.downurls,#g_dowload_small_net_data.downurls))
    end
    if g_is_downing_over then
    	self.LoadingBar_download:setPercent(99.9)	
    	self.Text_downnum:setString(string.format(g_getStrById(2878),99.9,#g_dowload_small_net_data.downurls,#g_dowload_small_net_data.downurls))
    end
    if g_is_commpress_over then
    	g_disGray(self.Button_get)
    	self.LoadingBar_download:setPercent(100)	
    	self.Text_downnum:setString(string.format(g_getStrById(2878),100,#g_dowload_small_net_data.downurls,#g_dowload_small_net_data.downurls))
    end
end

function UIDownloadReward:setPercentInfo(num,index)
	local maxNum = #g_dowload_small_net_data.downurls
	self.Text_downnum:setString(string.format(g_getStrById(2878),string.format("%0.1f",num/maxNum + (index - 1)*(100/maxNum)),index,maxNum))
	self.LoadingBar_download:setPercent(num/maxNum + (index - 1)*(100/maxNum))
	if g_is_commpress_over then
		g_disGray(self.Button_get)
	end
end

function UIDownloadReward:getReward()
	if g_player.loadrewarded == 1 then
		-- g_openTips("奖励已经领取")
		g_showTipsById(2911)
		self:close()
        if g_manager:find('UICityActivity') then
            g_manager:find('UICityActivity'):drawEventsAct()
        end
		return
	end
	if GameUserDefault.getString("is_compressed"..#g_dowload_small_net_data.downurls) ~= "ok" then
		g_openTips("下载完成才可以领取奖励哦")
	else
		NetWorkManager.sendMsg(msg_pb.MSGID_PLAYER_LOAD_AWARD_REQ)
	end
	self:close()
end


return UIDownloadReward