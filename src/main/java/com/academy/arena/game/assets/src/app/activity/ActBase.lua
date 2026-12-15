-- 活动之页面基类
-- {overwrite} uiInit 				创建界面根节点
-- {overwrite} drawUI 				绘制页面
--
-- @uiInit
-- 子类重写并设置界面路径创建根节点
--
-- @drawUI
-- 绘制页面
local ActBase = class('ActBase', UIBase)

--规则类型
ActBase.RULE_1024 		= 1024  --宝箱类型
ActBase.EXCHANGE_1023 	= 1023  --道具兑换类型
ActBase.CHARGE_1001 	= 1001  --充值领取
ActBase.CHARGE_1003 	= 1003  --钻石购买
ActBase.SPOTGOLD_9999 	= 9999  --点金大师
ActBase.SEVENDAY_1034 	= 1034  --特殊规则
ActBase.RULE_1033 		= 1033  --充值类型
ActBase.RULE_1040 		= 1040  --周记充值
ActBase.RULE_1035 		= 1035  --战令礼包
ActBase.RULE_1001 		= 1001  --充值类型
ActBase.RULE_1061 		= 1061  --抽指定次数
ActBase.ACTID1060 		= 1060  --决斗王国战令
--活动id
ActBase.ACTID1001 		= 1001  --8日登录
ActBase.ACTID1002 		= 1002  --7日狂欢
ActBase.ACTID6001 		= 6001  --觉醒试炼
ActBase.ACTID6005 		= 6005  --限时召唤
ActBase.ACTID1007 		= 1007  --流行铁锤
ActBase.ACTID1010 		= 1010  --成长基金
ActBase.ACTID1011 		= 1011  --首冲
ActBase.ACTID1013		= 1013	--历练
ActBase.ACTID1018		= 1018 	--闪电降临
ActBase.ACTID1009		= 1009 	--月卡
ActBase.ACTID1029		= 1029 	--次元崛起，全屏活动
ActBase.ACTID499		= 499 	--限时礼包
ActBase.ACTID6007		= 6007 	--超值基金
ActBase.ACTID1026		= 1026 	--特权 / 召唤礼包
ActBase.ACTID7001       = 7001  --跨服抽卡
ActBase.ACTID7002		= 7002 	--跨服试炼
ActBase.ACTID1020		= 1020 	--试炼
ActBase.ACTID6002		= 6002 	--新年狂欢
ActBase.ACTID1025		= 1025 	--新年狂欢
ActBase.ACTID1012		= 1012 	--每日首充
ActBase.ACTID1032		= 1032 	--问卷调查
ActBase.ACTID1004		= 1004 	--升级好礼
ActBase.ACTID1032		= 1032  --问卷调查
ActBase.ACTID1033		= 1033	--皮肤活动
ActBase.ACTID1015		= 1015	--遗迹迷宫
ActBase.ACTID1016		= 1016	--时空裂缝
ActBase.ACTID1034		= 1034	--应援楼
ActBase.ACTID1025		= 1025	--开服充值
ActBase.ACTID1030		= 1030	--美人翻牌夏日
ActBase.ACTID1035		= 1035 	--新基金
ActBase.ACTID1037		= 1037 	--神器抽奖
ActBase.ACTID1038		= 1038 	--神器走格子
ActBase.ACTID1039		= 1039 	--回退活动
ActBase.ACTID6003		= 6003 	--占卜
ActBase.ACTID1044		= 1044 	--大蛇购买
ActBase.ACTID1043		= 1043 	--粽子
ActBase.ACTID1040		= 1040  --地球意志
ActBase.ACTID7003		= 7003 	--全民竞技场
ActBase.ACTID500		= 500   --下载有礼
ActBase.ACTID1046		= 1046  --周卡
ActBase.ACTID1047       = 1047  --英雄收集
ActBase.ACTID1048		= 1048  
ActBase.ACTID1049		= 1049  
ActBase.ACTID1050		= 1050  
ActBase.ACTID1051		= 1051  
ActBase.ACTID1052		= 1052 -- 终生卡 
ActBase.ACTID1053		= 1053 --宝箱升级
ActBase.ACTID1042		= 1042
ActBase.ACTID1054		= 1054 --特权累充
ActBase.ACTID1055       = 1055 --自选活动
ActBase.ACTID6004       = 6004 --扭蛋
ActBase.ACTID1035       = 1035 --扭蛋
ActBase.ACTID6008       = 6008 --千抽
ActBase.ACTID6009       = 6009 --新服回馈
ActBase.ACTID1058       = 1058 --新服回馈
ActBase.ACTID1057       = 1057 --单笔充值
ActBase.ACTID1062       = 1062 --寻找皮卡丘
ActBase.ACTID1064       = 1064 --升星有礼
ActBase.ACTID1065       = 1065 --CODE GEASS
ActBase.ACTID1065       = 1066 --兑换好礼
ActBase.ACTID1071       = 1071 --17+


ActBase.handBoosConfigs = {} -- 图鉴英雄不需要展示的
ActBase.delayedConfigs = {}  -- 延时开放英雄
function ActBase:onInit()
	self:guideFrom()
	self.uType 				= 'ActBase'
	self.gmid 				= self.arg.gmid
	self.activityid 		= self.arg.activityid
	if self.arg.sinfo then
		self.gmid 				= self.arg.sinfo.gmid
		self.activityid 		= self.arg.sinfo.activityid
	end
	self.uifroms 			= {}
	self.tab 				= ActivityCache.getActivityDesp(self.arg.activityid,self._args.picture)

	self:uiInit()
	self:backendUpdate()
end

function ActBase:guideFrom( ... )
	if self._args.guide then
		for k,v in pairs(ActivityCache.datacaches) do
			if not self._args.picture then
				if v.sinfo and v.sinfo.activityid == self._args.activityid then
					self.arg =v
				elseif v.activityid == self._args.activityid then
					self.arg =v
				end
			else
				if v.sinfo and v.sinfo.activityid == self._args.activityid and v.sinfo.picture == self._args.picture then
					self.arg =v
				elseif v.activityid == self._args.activityid and v.picture == self._args.picture then
					self.arg =v
				end
			end
		end
	else
		self.arg = self._args
	end
end

function ActBase:onEnter()
	ActivityCache.actOpenOrRemove(self, 1)
	PushManager.push('UIWelfareTitle')
	PushManager.push('UIActivityTitle')
end

--子类重新，使用uiInit创建根节点
function ActBase:uiInit()
	self.needDraw = true
end

--后台刷新
function ActBase:backendUpdate()
	-- printLog(ActivityCache.datacaches[self.gmid])
	-- print('[ActBase]打开活动 data.gmid:', self.gmid, 'self.activityid:', self.activityid)
	-- print(self._args)
	self.reader 		= ActivityCache.datacaches[self.gmid]
	self:initData()
	-- if self.needDraw then
		self:drawUI()
	-- end
	
end

function ActBase:drawUI()
	
end

function ActBase:initData( ... )
	if self.reader and not self.reader.sinfo then
	    local data = self.reader
	    self.data = {}
	    self.data.rule = {}
		self.data.des = data.des
	    self.data.outside = data.outside
	    self.data.inside = data.inside
	    self.data.picture = data.picture
	    self.data.gmid = data.gmid
	    self.data.delayday = data.delayday
	    self.data.activityid = data.activityid
	    self.data.starttime = data.starttime
	    self.data.endtime = data.endtime
        self.data.parameters = {}
        self.data.lottery_pos = data.lottery_pos
        self.data.lottery_value = data.lottery_value
		for i,v in ipairs(data.parameters) do
			table.insert( self.data.parameters, v )
		end	
	    for i,v in ipairs(data.rule) do
	        local data = {}
	        data.index = v.index
	        data.rewardstatus = v.rewardstatus
	        data.award = {}
	        data.rewardpool = {}
	        
	        for _i,_v in ipairs(v.award) do
	            local award = {}
	            award.rewardtype = _v.rewardtype
	            award.configid = _v.configid
	            award.count = _v.count
	            table.insert( data.award, award )
	        end
	        data.ruletype = v.ruletype
	        data.condition = {}
	        for _i,_v in ipairs(v.condition) do
	            local condition = _v    
	            table.insert( data.condition, condition )
	        end

	        for _i,_v in ipairs(v.rewardpool) do
	        	local rewardpool = {}
	        	rewardpool.award = {}
	        	for j,k in ipairs(_v.award) do
	        		local award = {}
	        		award.rewardtype = k.rewardtype
		            award.configid = k.configid
		            award.count = k.count
		            table.insert(rewardpool.award,award)
	        	end
	        	table.insert(data.rewardpool,rewardpool)
	        end
			if	v.cost then
				data.cost = {}
				for _i,_v in ipairs(v.cost) do
					local cost = {}
					cost.configid = _v.configid  
					cost.count = _v.count
					cost.rewardtype = _v.rewardtype 
					table.insert( data.cost, cost )
				end
			end	

	        data.progress = v.progress
	        data.subid = v.subid
            data.describe = v.describe
	        table.insert( self.data.rule, data )
	    end
	end
end
--领奖更新
function ActBase:updateItem(reader)

end

--全局调用，活动倒计时
function ActBase:getActExitTimes()
	return 0
end

function ActBase:onReset()
end
function ActBase:onTuichu( ... )
	-- body
end
function ActBase:onExit()
	if self._args.g_openfirst_popup then
		if g_city_activity and g_openfirst_popup and #g_openfirst_popup > 0 then
			g_city_activity:delayFunc(function ()
				local opened = false
				for i,v in ipairs(g_openfirst_popup) do
					if v.open == 0 then
						v.open = 1
						opened = true
						g_openDlgWithName(ActivityCache.getActivityDesp(v.actdes.Activityid, v.actdes.Photoid).s_activity, DlgManager._tips, {guide = true, activityid = v.actdes.Activityid, picture = v.actdes.Photoid, g_openfirst_popup = true}) --ActBase  -- 全屏活动
					end
				end
				if not opened then
					g_first_popup_opening = nil
					if not g_hook_time_opend and g_player.lv >= g_tab('TAB_GlobleValue', 10297, 'Value') and (g_server_time - g_player.boxaward_time) / 3600 >= g_tab('TAB_GlobleValue', 10298, 'Value') then
						g_openDlgWithName("UIActivityHook")
					end
				end
			end)
		end
	end
	ActivityCache.actOpenOrRemove(self, 0)
	self:onTuichu()
	return print("onExit:",self.__cname)
end

return ActBase