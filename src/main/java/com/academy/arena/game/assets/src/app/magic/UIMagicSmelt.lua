
local UIMagicSmelt = class("UIMagicSmelt", UIBase)

function UIMagicSmelt:onInit()
	self.csbPath = "res/ccs/UIMagicSmelt.csb"
	self:createNode()
	g_loadTextureByCode(self.nodes.Image_8,"res/icon/UITitle/title_109.png",self)
	self:addTouchEventListenerWithType(self.nodes.Panel_touch,handler(self, self.close))
	self:addTouchEventListenerWithType(self.nodes.Button_fast_get,handler(self, self.fastSet))
	self:addTouchEventListenerWithType(self.nodes.Button_fast_to,handler(self, self.smelt))

	-- NetWorkManager.sendMsg(msg_pb.MSGID_ARTIFACT_SKIN_LIST_REQ)
	self:drawUI()
end

function UIMagicSmelt:drawUI( ... )
	self.nodes.Panel_magic_now:removeAllChildren()
	self.nodes.Panel_magic_next:removeAllChildren()
	-- g_loadTextureByCode(self.nodes.Image_money,"res/icon/Item/item_"..g_tab("TAB_ArtifactSmelt",1,"u_Target")[1] ..".png",self)
	g_createClickIcon(self.nodes.Image_money, g_tab("TAB_ArtifactSmelt",1,"u_Target")[1], self)
	self.nodes.Text_cost_num:setString(ItemCache.getItemCount(g_tab("TAB_ArtifactSmelt",1,"u_Target")[1]))
	g_gray(self.nodes.Button_fast_to)
end

function UIMagicSmelt:fastSet( ... )
	local have = false
	local haveItem = {}
	for i,v in ipairs(g_tabSrc("TAB_ArtifactSmelt")) do
		print("-=-=-=-=",ItemCache.getItemCount(v.SmeltID),v.SmeltID)
		if ItemCache.getItemCount(v.SmeltID) > 0 then
			have = true
			table.insert(haveItem,v)
		
		end
	end
	if next(haveItem) then
			local data =haveItem[ math.random(1,#haveItem)]
			self:drawItem({configid = data.SmeltID,Target = data.u_Target})
	end		
	if not have then
		g_showTipsById(2082)
	end
	-- ItemCache.getItemInfo()
end

function UIMagicSmelt:drawItem( sender )
	self.nodes.Panel_magic_now:removeAllChildren()
	self.nodes.Panel_magic_next:removeAllChildren()
	dump(sender)

	local nitem = G_ItemAll:icon({configid = sender.configid, netData = {count = ItemCache.getItemCount(sender.configid)}})
	self.nodes.Panel_magic_now:addChild(nitem)
	g_showItemTips(self.nodes.Panel_magic_now, {configid = sender.configid})

	local nitem = G_ItemAll:icon({configid = sender.Target[1], netData = {count = ItemCache.getItemCount(sender.configid) * sender.Target[2]}})
	self.nodes.Panel_magic_next:addChild(nitem)
	g_showItemTips(self.nodes.Panel_magic_next, {configid = sender.Target[1]})

	self.nodes.Button_fast_to.itemid = sender.configid
	self.nodes.Button_fast_to.itemcount = ItemCache.getItemCount(sender.configid)
	g_disGray(self.nodes.Button_fast_to)
end

function UIMagicSmelt:smelt( sender )
	g_openDlgWithName("UISureAgain"):setData(g_getStrById(3556), function()
		print("================",sender.itemid,sender.itemcount)
		local reader = artifact_pb.MSG_ARTIFACT_SKIN_SMELT_REQ() 
		reader.itemid = sender.itemid
		reader.itemcount = sender.itemcount
		NetWorkManager.sendMsg(msg_pb.MSGID_ARTIFACT_SKIN_SMELT_REQ,reader)
	end)
end

function UIMagicSmelt:onMessage(msgid, reader)
	if msgid == msg_pb.MSGID_ARTIFACT_SKIN_SMELT_RESP then
		if reader.returncode == 0 then
			g_award(reader)
			self:drawUI()
			-- g_openDlgWithName("UIMagicMagically"):drawActivate()
			NetWorkManager.sendMsg(msg_pb.MSGID_ARTIFACT_SKIN_LIST_REQ)
		end
	end
end

return UIMagicSmelt