local UIActivityTitleFightEnd = class('UIActivityTitleFightEnd', UIBase)

function UIActivityTitleFightEnd:onInit()
	self.csbPath = 'res/ccs/UIActivityTitleFightEnd.csb'
	self:createNode()
	self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))
	-- self:addTouchEventListenerWithType(self.nodes.Button_afresh, handler(self, self.btnAfresh))
	-- self:addTouchEventListenerWithType(self.nodes.Button_save, handler(self, self.btnSave))
	self:addTouchEventListenerWithType(self.nodes.Image_data, handler(self, self.btnData))
	local effect = GameEffect.createEffect(self,4,7,nil,nil,false)
    effect:setPosition(self.nodes.Panel_win_effect:getContentSize().width/2,self.nodes.Panel_win_effect:getContentSize().height/2)
    effect:setAnimation(0,"animation_2",false)
    effect:addTo(self.nodes.Panel_win_effect)
    self.nodes.Text_fight_fun:setString(string.format(g_getStrById(179), g_getStrById(2141 + self._args.trialact.difficulty)))
    self.nodes.Text_hurt_num:setString(self._args.trialact.hurt)
    self.nodes.Text_integral_num:setString(self._args.trialact.score)
    self.nodes.Text_des_1:hide()
    if self._args.trialact.battledata.returncode == 1 then
    	self.nodes.Panel_btn:hide()
    	if #self._args.trialact.award < 4 then
	    	g_centerDrawAward(self._args.trialact.award, self.nodes.ListView_reward, self.nodes.Panel_item)
    	else
	    	for i,v in ipairs(self._args.trialact.award) do
	    		local Panel_item = self.nodes.Panel_item:clone()
				g_showItemTips(Panel_item, {configid = v.configid, netData = {count = v.count}})
				Panel_item:addChild(G_ItemAll:icon({configid = v.configid, netData = {count = v.count}}))
	    		self.nodes.ListView_reward:pushBackCustomItem(Panel_item)
	    	end
	    end
    else
    	self.nodes.ListView_reward:hide()
    	self.nodes.Text_fight_first:hide()
    	self.nodes.Image_Sure_Gg:setContentSize(self.nodes.Image_Sure_Gg:getContentSize().width, 400)
    	self.nodes.Panel_btn:setPositionY(380)
    end
    if self._args.trialact.score > self._args.trialact.lastscore then
    	self.nodes.Image_hurt_arrow:show()
    	self.nodes.Image_hurt_arrow_0:hide()
    	self.nodes.Image_integral_arrow:show()
    	self.nodes.Image_integral_arrow_0:hide()
    	g_loadTextureByCode(self.nodes.Image_stamp, 'res/icon/UIActivity/activity_title_fight_1.png', self)
    	g_loadTextureByCode(self.nodes.Image_stamp_0, 'res/icon/UIActivity/activity_title_fight_5.png', self)
    elseif self._args.trialact.score > 0 and self._args.trialact.score == self._args.trialact.lastscore then
    	self.nodes.Text_des_1:show()
    	self.nodes.Image_hurt_arrow:hide()
    	self.nodes.Image_hurt_arrow_0:hide()
    	self.nodes.Image_integral_arrow:hide()
    	self.nodes.Image_integral_arrow_0:hide()
    	g_loadTextureByCode(self.nodes.Image_stamp, 'res/icon/UIActivity/activity_title_fight_1.png', self)
    	g_loadTextureByCode(self.nodes.Image_stamp_0, 'res/icon/UIActivity/activity_title_fight_2.png', self)
    else
    	self.nodes.Text_des_1:show()
    	self.nodes.Image_hurt_arrow:hide()
    	self.nodes.Image_hurt_arrow_0:show()
    	self.nodes.Image_integral_arrow:hide()
    	self.nodes.Image_integral_arrow_0:show()
    	g_loadTextureByCode(self.nodes.Image_stamp, 'res/icon/UIActivity/activity_title_fight_3.png', self)
    	g_loadTextureByCode(self.nodes.Image_stamp_0, 'res/icon/UIActivity/activity_title_fight_4.png', self)
    end
end

function UIActivityTitleFightEnd:btnData()
	for i,v in ipairs(g_tabSrc('TAB_Trial')) do
		if v.GroupId == self._args.trialact.groupid and v.Difficulty == self._args.trialact.difficulty + 1 then
			g_openDlgWithName("UIFightData", nil, {
				notes = self._args.trialact.battledata.notes,
				battledata = self._args.trialact.battledata,
				leftName = g_player.name,
				rightName = g_tab('TAB_Monster', v.u_MonsterId[1][1], 's_Name'),
				result = self._args.trialact.battledata.returncode
			})
			break
		end
	end
	
end

function UIActivityTitleFightEnd:btnAfresh()
	g_openDlgWithNameMore("UILine",DlgManager._ui,{
		_type = GameConst.FIGHT_TYPE_10000, 
		line_type = 1,
		trialact = {
			difficulty = self._args.trialact.difficulty,
			groupid = self._args.trialact.groupid,
		},
		aviewbase = self._args.trialact.aviewbase
	})

	g_closeDlgWithName('UIActivityTitleFighting')
	g_closeActivityView()

	if g_manager:find('UIActivityTitleFightEnd') then
		self:close()
	end
end

function UIActivityTitleFightEnd:btnSave()
	local reader = activity_pb.MSG_ACTIVITY_TRIAL_SAVE_REQ()
	reader.save = 1
	NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_TRIAL_SAVE_REQ, reader)

	self:close()
end

return UIActivityTitleFightEnd