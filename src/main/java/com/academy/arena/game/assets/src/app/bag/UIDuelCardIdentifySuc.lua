local UIDuelCardIdentifySuc = class('UIDuelCardIdentifySuc', UIBase)

function UIDuelCardIdentifySuc:onInit()
	self.csbPath = "res/ccs/UIDuelCardIdentifySuc.csb"
	self:createNode()
	self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))
	self:addTouchEventListenerWithType(self.nodes.Button_close, handler(self, self.closeUI))
	self:addTouchEventListenerWithType(self.nodes.Button_go, handler(self, self.gotoBag))
	local localdata = g_tab("TAB_Item", self._args.configid)
	dump(self._args.configid)
	dump(localdata)
	self.nodes.Text_card_name:setString(localdata.s_Name)
	g_setLabelScale(self.nodes.Text_card_name)
	if g_tab('TAB_DuelCard', localdata.CardId, 'NameType') == 1 then
		self.nodes.Text_card_name:setFontSize(16)
	end
	-- self.nodes.Text_card_name:setColor(g_convertColor(g_tab("TAB_Color",localdata.Quality+1,"s_Color")))
	self.nodes.Text_card_des:setString(string.format(g_getStrById(3391), g_tab('TAB_DuelCard', localdata.CardId, 's_Features')))
	g_setLabelScale(self.nodes.Text_card_des)
	g_loadTextureByCode(self.nodes.Image_card, 'res/icon/UIDuelCard/duelcard_'..localdata.Quality..'.png', self)
	g_loadTextureByCode(self.nodes.Image_rank, 'res/icon/UIDuelCard/duelcard_rank_'..localdata.Quality..'.png', self)
	g_loadTextureByCode(self.nodes.Image_card_role, 'res/icon/UIDuelCard/duelcard_role_'..localdata.Icon..'.png', self)
	print('res/icon/UIDuelCard/duelcard_role_'..localdata.Icon..'.png')

	local effect = GameEffect.createEffect(self,4,189,nil,nil,false)
    effect:setPosition(self.nodes.Panel_advup_effect:getContentSize().width/2,self.nodes.Panel_advup_effect:getContentSize().height/2)
    effect:setAnimation(0,"animation",false)
    effect:addTo(self.nodes.Panel_advup_effect)
end

function UIDuelCardIdentifySuc:closeUI()
	self:opennext()
	self:close()
end

function UIDuelCardIdentifySuc:gotoBag()
	self:opennext()
	self:close()
	g_openUIBySouceType(80)
end

function UIDuelCardIdentifySuc:opennext()
	if #DueldiskCache.openlist > 0 then
		g_delay(0.2, function()
			g_openDlgWithName('UIDuelCardIdentifySuc', nil, {configid = table.remove(DueldiskCache.openlist)})
		end)
	end
end

return UIDuelCardIdentifySuc