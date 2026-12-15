-- 活动之分类活动基类，一个入口包含一众活动
-- {overwrite} uiInit 				创建界面根节点
-- {overwrite} drawTabActivityinfo	绘制具体活动页信息
-- 
-- @uiInit
-- 子类重写并设置界面路径创建根节点
--
-- @drawTabActivityinfo
-- 子类重写并创建具体某项活动页面
local AViewBase = class('AViewBase', UIBase)

function AViewBase:onInit()
	self.oriargs = table.clone(self._args) --界面回跳原始参数
	self:guideFrom()
	self.uType 		= 'AViewBase'
	self.postable 	= ActivityCache.getPostableBy(self._args.outside, self.oriargs.nolimit)
	self.gmid 		= self._args.gmid  --战斗退出打开

	self:uiInit()
	self:addTouchEventListenerWithType(self.nodes.Button_back, handler(self, self.closeUI))

	self:createTablist()
end

function AViewBase:guideFrom( ... )
	if self._args.guide then
		for k,v in pairs(ActivityCache.datacaches) do
			if not self._args.picture then
				if v.sinfo and v.sinfo.activityid == self._args.activityid then
					self._args = v.sinfo
				elseif v.activityid == self._args.activityid then
					self._args = v
				end
			else
				if v.sinfo and v.sinfo.activityid == self._args.activityid and v.sinfo.picture == self._args.picture then
					self._args = v.sinfo
				elseif v.activityid == self._args.activityid and v.picture == self._args.picture then
					self._args = v
				end
			end
		end
	end
end

function AViewBase:onEnter()
	ActivityCache.actOpenOrRemove(self, 1)
end

--子类重新，使用uiInit创建根节点
function AViewBase:uiInit()
	
end

--活动列表
function AViewBase:createTablist()
	self.nodes.ListView_activity:removeAllChildren()
	local rewardindex = nil
	for i,v in ipairs(self.postable) do
		local activityid            = v.activityid
		local picture            	= v.picture
		local activityname          = v.activityname
		local gmid                  = v.gmid
		local inside                = v.inside
		local outside               = v.outside
		if v.sinfo ~= nil then
			activityid        		= v.sinfo.activityid
			picture            		= v.sinfo.picture
			activityname            = v.sinfo.activityname
			gmid            		= v.sinfo.gmid
			inside                	= v.sinfo.inside
			outside                	= v.sinfo.outside
		end
		print('[CreateTab] v.gmid', gmid, 'v.activityname', activityname, 'v.activityid', activityid, 'v.picture', picture, 'v.inside', inside, 'v.outside', outside)
		local tab 					= ActivityCache.getActivityDesp(activityid, picture)
		local Item 					= self.nodes.Panel_type:clone()
		local Text_type 			= g_seekWidgetByName(Item, 'Text_type')
		local Image_type 			= g_seekWidgetByName(Item, 'Image_type')
		local Text_cross_type 		= g_seekWidgetByName(Item, 'Text_cross_type')
		local Image_cross_type 		= g_seekWidgetByName(Item, 'Image_cross_type')
		
		
		local Button_crossing 		= g_seekWidgetByName(Item, 'Button_crossing', handler(self, self.tabbuttonSelected))
		local Panel_cross_select 	= g_seekWidgetByName(Item, 'Panel_cross_select', handler(self, self.tabbuttonSelected))
		Button_crossing.gmid  		= gmid
		if Panel_cross_select then
			Panel_cross_select.gmid  = gmid
			Text_cross_type:setString(activityname)
			g_loadTextureByCode(Image_cross_type, "res/icon/UIActivity/activity_"..tab.Buttonid..".png",self)
			
		end
		Item.data 					= v
		Item.gmid 					= gmid
		Item.activityid 			= activityid
		Item.picture 				= picture
		Item.tab  					= tab
		Item.Button_crossing        = Button_crossing
		Item.Panel_select_effect	= g_seekWidgetByName(Item, 'Panel_select_effect')
		Item.Image_select 			= g_seekWidgetByName(Item, 'Image_select')
		Item.Panel_cross_select 	= g_seekWidgetByName(Item, 'Panel_cross_select')
		Text_type:setString(activityname)
		g_setLabelScale(Text_type)
		g_loadTextureByCode(Image_type, "res/icon/UIActivity/activity_"..tab.Buttonid..".png",self)
		self.nodes.ListView_activity:pushBackCustomItem(Item)
		local pushtype = 1
		if activityid == ActBase.ACTID6001 then
			pushtype = 3
			self:addReddot(self.__cname, Button_crossing, -20, -35, ActivityCache.reddotEachActRewards, 3, {gmid = gmid}, activityid..picture)
		elseif activityid == ActBase.ACTID6003 then
			pushtype = 3
			self:addReddot(self.__cname, Button_crossing, -20, -35, ActivityCache.reddotEachActRewards, 3, {gmid = gmid}, activityid..picture)
		elseif activityid == ActBase.ACTID1007 then
			pushtype = 3
			self:addReddot(self.__cname, Button_crossing, -20, -35, ActivityCache.reddotEachActRewards, 3, {gmid = gmid}, activityid..picture)
		elseif activityid == ActBase.ACTID1039 then
			pushtype = 3
			self:addReddot(self.__cname, Button_crossing, -20, -35, ActivityCache.reddotEachActRewards, 3, {gmid = gmid}, activityid..picture)	
		else
			pushtype = 1
			self:addReddot(self.__cname, Button_crossing, -20, -35, ActivityCache.reddotEachActRewards, 1, {gmid = gmid}, activityid..picture)
		end
		if not rewardindex then
			if ActivityCache.reddotEachActRewards(pushtype, {gmid = gmid}, self.__cname, Button_crossing:getName(), activityid..picture) then
				rewardindex = i
			end
		end
	end
	self:showReddot()
	
	local itemcells = self.nodes.ListView_activity:getItems()
	local posindex = nil
	for i,v in ipairs(self.postable) do
		local gmid = v.gmid
		if v.sinfo then
			gmid = v.sinfo.gmid
		end
		if gmid == self.gmid then
			posindex = i
			break
		end
	end
	local Button_crossing = nil
	if not posindex then
		if #itemcells > 0 then
			if rewardindex then
				Button_crossing = itemcells[rewardindex].Button_crossing
				self.nodes.ListView_activity:jumpToItem(rewardindex - 1, cc.p(0.5,0.5), cc.p(0,0))
			else
				Button_crossing = itemcells[1].Button_crossing
			end
		end
	else
		Button_crossing = itemcells[posindex].Button_crossing
		self.nodes.ListView_activity:jumpToItem(posindex - 1, cc.p(0.5,0.5), cc.p(0,0))
	end
	if Button_crossing then
		self:setReddotLive(Button_crossing)
		self:tabbuttonSelected(Button_crossing)
	end
end

function AViewBase:tabbuttonSelected(sender)
	if self.touchGmid and self.touchGmid == sender.gmid then
		return
	else
		self.touchGmid = sender.gmid	
	end	
	local openitem = nil
	for i,Item in ipairs(self.nodes.ListView_activity:getItems()) do
		if sender.gmid == Item.gmid then
			if self.actui and self.actui.__cname then
				self.actui:onReset()
				g_closeDlgWithName(self.actui.__cname)
			end
			self.gmid = Item.gmid;
			Item.Image_select:show()
			Item.Panel_select_effect:removeAllChildren()
			if Item.tab.Effectid > 0 then
				local Effect = GameEffect.createEffect(self,4,Item.tab.Effectid,nil,nil,true,false)
			    Effect:addTo(Item.Panel_select_effect)
			    Effect:setPosition(Item.Panel_select_effect:getContentSize().width/2,Item.Panel_select_effect:getContentSize().height/2)
			    Effect:setAnimation(0,"animation",true)
			end
			openitem = Item
			if Item.Panel_cross_select then
				Item.Panel_cross_select:show()
				Item.Button_crossing:hide()
			end
		else
			Item.Image_select:hide()
			Item.Panel_select_effect:removeAllChildren()
			if Item.Panel_cross_select then
				Item.Panel_cross_select:hide()
				Item.Button_crossing:show()
				Item.Image_select:show()
			end
		end
	end
	if openitem then
		self:drawTabActivityinfo(openitem)
	end
	if g_manager:find('UIActivitySupportMission') then
		g_manager:find('UIActivitySupportMission'):closeUI()
	end
end

--子类重写，活动显示
function AViewBase:drawTabActivityinfo(Item)
	-- printLog(ActivityCache.datacaches[Item.gmid])
	-- print('[AViewBase]打开活动 Item.gmid:', Item.gmid)
	-- print(Item)
	if self:openOtherView(Item) then
		self:delayFunc(function () --第一个活动直接打开的无法自己关闭
			g_closeActivityView()
		end)
	else
		self.actui = g_openDlgWithName(ActivityCache.getActivityDesp(Item.activityid, Item.picture).s_activity, DlgManager._ui, ActivityCache.datacaches[Item.gmid], 8888)
		self.actui.aviewbase = {
			__cname 	= self.__cname,
			__gmid      = Item.gmid,
			__actid     = Item.activityid,
			__outside 	= self._args.outside
		}
		self.actui.oriargs 	= self.oriargs
		self.oriargs 		= nil
		dump(self.actui.aviewbase)
	end
end

--是否其他界面介入
function AViewBase:openOtherView(Item)
	if ActBase.ACTID6001 == Item.activityid and FightCache.battleData[GameConst.FIGHT_TYPE_8000] then
		if g_manager:findMore("UILine",GameConst.FIGHT_TYPE_8000) then
			return true
		end
		local u_ShowMonster = g_tab("TAB_ExtremeTraining",TrainingCache.TrainingCacheData.chapterid,"u_ShowMonster")
		local heroData = g_tab("TAB_Hero",u_ShowMonster[TrainingCache.TrainingCacheData.bossindex])
		if not heroData then
			heroData = g_tab("TAB_Monster",u_ShowMonster[TrainingCache.TrainingCacheData.bossindex])
		end
		g_openDlgWithNameMore("UILine",DlgManager._ui,{
			_type = GameConst.FIGHT_TYPE_8000, 
			rightname = heroData.s_Name,
			line_type = 12,
			aviewbase = {
				__cname 	= self.__cname,
				__gmid      = Item.gmid,
				__actid     = Item.activityid,
				__outside 	= self._args.outside
			}
		})
		return true
	elseif ActBase.ACTID7002 == Item.activityid and FightCache.battleData[GameConst.FIGHT_TYPE_10000] then
		if g_manager:findMore("UILine",GameConst.FIGHT_TYPE_10000) then
			return true
		end
		g_openDlgWithNameMore("UILine",DlgManager._ui,{
				_type = GameConst.FIGHT_TYPE_10000, 
				line_type = 12,
				otherData = FightCache.battleData[GameConst.FIGHT_TYPE_10000].otherData,
				aviewbase = {
					__cname 	= self.__cname,
					__gmid      = Item.gmid,
					__actid     = Item.activityid,
					__outside 	= self._args.outside
				}
			})
		return true
	elseif ActBase.ACTID1038 == Item.activityid and FightCache.battleData[GameConst.FIGHT_TYPE_10001] then
		if g_manager:findMore("UILine",GameConst.FIGHT_TYPE_10001) then
			return true
		end
		g_openDlgWithNameMore("UILine",DlgManager._ui,{
				_type = GameConst.FIGHT_TYPE_10001, 
				line_type = 12,
				otherData = FightCache.battleData[GameConst.FIGHT_TYPE_10001].otherData,
				aviewbase = {
					__cname 	= self.__cname,
					__gmid      = Item.gmid,
					__actid     = Item.activityid,
					__outside 	= self._args.outside
				}
			})
		return true
	end
end

--后台刷新
function AViewBase:backendUpdateList()
	self.postable = ActivityCache.getPostableBy(self._args.outside)
	for i,v in ipairs(self.postable) do
		if v.sinfo ~= nil and v.sinfo.gmid == self.gmid then
			return
		end
		if v.gmid == self.gmid then
			self:showReddot()
			return
		end
	end

	if false then
		self.actui:close()
		self.actui = nil
	else
		-- g_showTipsById(1097)
	end
	-- self:createTablist() --刷新不重绘
end

function AViewBase:showBackButton()
	self.nodes.Button_back:show()
end

function AViewBase:hideBackButton()
	self.nodes.Button_back:hide()
end

function AViewBase:closeUI()
	g_closeActivityView()
end

function AViewBase:onExit()
	ActivityCache.actOpenOrRemove(self, 0)
	return print("onExit:",self.__cname)
end	

return AViewBase