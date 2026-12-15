local UIExpedUseBuild = class("UIExpedUseBuild",UIBase)

function UIExpedUseBuild:onInit()
    self.csbPath = 'res/ccs/UIExpedUseBuild.csb'
    self:createNode()
    self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))
    self:hide()
    NetWorkManager.sendMsg(msg_pb.MSGID_EXPEDITION_HERO_LIST_REQ)
    -- 1   治疗剂
	-- 2   医疗舱
	-- 3   路障机关
	-- 4   路障
	-- 5   粮草
	-- 6   法阵
	-- 7   传送阵
	-- 8   印记
	-- 9   普通怪物
	-- 10  障碍
	-- 11  宝箱
	-- 12  援军
	-- 13  陷阱怪物
	-- 14  陷阱伏兵
	-- 15  复活怪物
	-- 16  路障怪物
    self.block = self._args.block
    g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_93.png",self)
    local blockd
    for i,v in ipairs(ExpeditionCache.blocks) do
        if v.blockid == self.block.blockid then
            blockd = v
        end
    end

    self.nodes.Text_player_name:setString(g_tab('TAB_ExpeditionEvent', self.block.type, 's_Name'))
    self.nodes.Text_integral:setString(g_tab('TAB_ExpeditionEvent', self.block.type, 's_Describe'))
    if self.block.btype == 6 then
    	local proptimg
    	if blockd.opened == 1 then
    		if g_tab('TAB_ExpeditionEvent', self.block.type, 'SubType') == 1 then
    			proptimg = self.block.btype .. '_1'
    		else
    			proptimg = self.block.btype .. '_21'
    		end
    	else
    		if g_tab('TAB_ExpeditionEvent', self.block.type, 'SubType') == 1 then
    			proptimg = self.block.btype
    		else
    			proptimg = self.block.btype .. '_20'
    		end
    	end
    	g_loadTextureByCode(self.nodes.Image_build, 'res/icon/UIExped/exped_prop_'..proptimg..'.png', self)
    else
    	g_loadTextureByCode(self.nodes.Image_build, 'res/icon/UIExped/exped_prop_'..self.block.btype..'.png', self)
    end
    dump(blockd)
    if blockd.opened == 1 then
    	g_gray(self.nodes.Button_challenge)
    	self.nodes.Text_challenge:setString(g_getStrById(3217))
    else
    	self:addTouchEventListenerWithType(self.nodes.Button_challenge, function()

    		if self.block.btype == 1 then --治疗剂
    			local cure
    			-- for i,v in ipairs(ExpeditionCache.hero) do
    			-- 	if v.hpper > 0 and v.hpper < 10000 then
    					cure = true
    			-- 	end
    			-- end
    			print('-cure-', cure)
    			if cure then
    				local reader = expedition_pb.MSG_EXPEDITION_CLICK_REQ()
		    		reader.blockid = self.block.blockid
		    		NetWorkManager.sendMsg(msg_pb.MSGID_EXPEDITION_CLICK_REQ, reader)
		    		g_showTipsById(3196)
		    		self:close()
    			else
    				g_showTipsById(3183)
    			end
    		elseif self.block.btype == 2 then -- 复活
    			local revive
    			-- for i,v in ipairs(ExpeditionCache.hero) do
    			-- 	if v.hpper == 0 then
    					revive = true
    			-- 	end
    			-- end
    			if revive then
    				local reader = expedition_pb.MSG_EXPEDITION_CLICK_REQ()
		    		reader.blockid = self.block.blockid
		    		NetWorkManager.sendMsg(msg_pb.MSGID_EXPEDITION_CLICK_REQ, reader)
		    		g_showTipsById(3197)
		    		self:close()
    			else
    				g_showTipsById(3184)
    			end
    		else
    			if self.block.btype == 5 then
    				g_showTipsById(3200)
    			elseif self.block.btype == 3 then
    				g_showTipsById(3199)
    			elseif self.block.btype == 6 then
    				if g_tab('TAB_ExpeditionEvent', self.block.type, 'SubType') == 1 then
    					g_showTipsById(3202)
    				else
    					g_showTipsById(3201)
    				end
    			end
    			print('-self.block.blockid-', self.block.blockid)
    			local reader = expedition_pb.MSG_EXPEDITION_CLICK_REQ()
	    		reader.blockid = self.block.blockid
	    		NetWorkManager.sendMsg(msg_pb.MSGID_EXPEDITION_CLICK_REQ, reader)
	    		self:close()
    		end
    	end)
    end
end

function UIExpedUseBuild:onMessage(msgid, reader)
	if msgid == msg_pb.MSGID_EXPEDITION_HERO_LIST_RESP and reader.returncode == 0 then
		self:show()
	end
end

return UIExpedUseBuild