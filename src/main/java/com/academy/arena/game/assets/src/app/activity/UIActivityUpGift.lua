local UIActivityUpGift  = class("UIActivityUpGift",ActBase)

function UIActivityUpGift:uiInit()
    self.csbPath = 'res/ccs/UIActivityUpGift.csb'
	self:createNode()


    self.Button_question = g_seekWidgetByName(self._root,"Button_question",handler(self,self.openRule))
    self.Panel_reward = g_seekWidgetByName(self._root,"Panel_reward")

    self.Image_left_bg = g_seekWidgetByName(self._root,"Image_left_bg")
    self.ListView_goods_left = g_seekWidgetByName(self.Image_left_bg,"ListView_goods")
    self.Image_right_bg = g_seekWidgetByName(self._root,"Image_right_bg")
    self.ListView_goods_right = g_seekWidgetByName(self.Image_right_bg,"ListView_goods")


    self.Image_gift_1 = g_seekWidgetByName(self._root,"Image_gift_1")
    self.Image_jihuo_1 = g_seekWidgetByName(self.Image_gift_1,"Image_jihuo")
    self.Image_poke_1 = g_seekWidgetByName(self.Image_gift_1,"Image_poke")
    self.Button_look_1 = g_seekWidgetByName(self.Image_gift_1,"Button_look",handler(self,self.lookBox))
    self.Button_look_1.index = 1
    self.Image_2_left = g_seekWidgetByName(self.Image_gift_1,"Image_2")
    self.Image_gift_2 = g_seekWidgetByName(self._root,"Image_gift_2")
    self.Image_jihuo_2 = g_seekWidgetByName(self.Image_gift_2,"Image_jihuo")
    self.Image_poke_2 = g_seekWidgetByName(self.Image_gift_2,"Image_poke"):hide()
    self.Button_look_2 = g_seekWidgetByName(self.Image_gift_2,"Button_look",handler(self,self.lookBox))
    self.Button_look_2.index = 2
    self.Image_2_right = g_seekWidgetByName(self.Image_gift_2,"Image_2"):hide()

    self.Panel_big = g_seekWidgetByName(self._root,"Panel_big")
    self.Button_up_gift = g_seekWidgetByName(self._root,"Button_up_gift",handler(self,self.boxUp))
    self.ListView_reward = g_seekWidgetByName(self._root,"ListView_reward")
    self.Text_num = g_seekWidgetByName(self._root,"Text_num")
    
    self.Image_right_bg =  g_seekWidgetByName(self._root,"Image_right_bg")
    self.Text_part = g_seekWidgetByName(self.Image_right_bg,"Text_part")
end

function UIActivityUpGift:drawUI(  )
    
    if self.notdraw == true then  --领奖后，屏蔽cache的主动刷新
        -- self.notdraw = false
        return
    end

    self.picture = self.data.picture
    
    self.awardBigBox = {}
    self.boxCount = 0
    self.listAward = {}
    if self.picture == 2 then
        self.Text_part:setString(g_getStrById(3323))
    end
    -- g_loadTextureByCode(self.Image_gift_1,"res/icon/UIActivityUpGift/activityup_"..self.picture.."_1"..".png",self)
    -- g_loadTextureByCode(self.Image_jihuo_1,"res/icon/UIActivityUpGift/activityup_"..self.picture.."_1"..".png",self)
    g_loadTextureByCode(self.Image_gift_2,"res/icon/UIActivityUpGift/activityup_"..self.picture.."_2"..".png",self)
    g_loadTextureByCode(self.Image_jihuo_2,"res/icon/UIActivityUpGift/activityup_"..self.picture.."_2"..".png",self)
    self.Image_gift_1:getVirtualRenderer():setState(1)
    self.Image_gift_2:getVirtualRenderer():setState(1)
    -- dump(self.data)
    for i,v in ipairs(self.data.rule) do
        if v.ruletype == 1035 then
            self.awardBigBox = v
        else
            table.insert( self.listAward, v )
        end
    end
   
    
    self.payData = RechargeCache.getRechargeDataByChargeid(self.awardBigBox.condition[2])
    -- dump(self.payData)
    self:sortData()
    self.Text_num:setString(self.boxCount)
    local drop = g_tab("TAB_Item",self.listAward[1].award[1].configid,"DropID")
    self.leftBox = g_getRewardByDropId(drop)
    -- table.sort(self.leftBox,function ( a,b )
    --     if g_tab("TAB_Item",a.configid,"Sequence") ~= g_tab("TAB_Item",b.configid,"Sequence")  then
    --         return g_tab("TAB_Item",a.configid,"Sequence") > g_tab("TAB_Item",b.configid,"Sequence")
    --     end
    --     if a.itemNum ~= b.itemNum  then
    --         return a.itemNum > b.itemNum
    --     end
    -- end )
    self.ListView_goods_left:removeAllChildren()
    for i,v in ipairs(self.leftBox) do
        local item = self.Panel_big:clone()
        local panle_good = g_seekWidgetByName(item,"Panel_good")
        local Image_1 = g_seekWidgetByName(item,"Image_1"):hide()
        local nitem = G_ItemAll:icon({configid = v.configid,netData = v.netData})
        g_showItemTips(item,{configid = v.configid})
        panle_good:addChild(nitem)
        self.ListView_goods_left:pushBackCustomItem(item)
    end
    local drop2 = g_tab("TAB_Item",self.listAward[1].cost[1].configid,"DropID")
    self.rightBox = g_getRewardByDropId(drop2)
    -- table.sort(self.rightBox,function ( a,b )
    --     if g_tab("TAB_Item",a.configid,"Sequence") ~= g_tab("TAB_Item",b.configid,"Sequence")  then
    --         return g_tab("TAB_Item",a.configid,"Sequence") > g_tab("TAB_Item",b.configid,"Sequence")
    --     end
    --     if a.itemNum ~= b.itemNum  then
    --         return a.itemNum > b.itemNum
    --     end
    -- end )
    self.ListView_goods_right:removeAllChildren()
    for i,v in ipairs(self.rightBox) do
        local item = self.Panel_big:clone()
        local panle_good = g_seekWidgetByName(item,"Panel_good")
        local Image_1 = g_seekWidgetByName(item,"Image_1"):hide()
        local nitem = G_ItemAll:icon({configid = v.configid,netData = v.netData})
        g_showItemTips(item,{configid = v.configid})
        panle_good:addChild(nitem)
        self.ListView_goods_right:pushBackCustomItem(item)
    end
    self.Image_jihuo_2:getVirtualRenderer():setState(1)
    if self.awardBigBox.progress ~= 0 then
        self.Image_poke_2:show()
        self.Button_up_gift:hide()
        self.Image_2_right:show()
        self.Image_2_left:hide()
        self.Image_jihuo_2:getVirtualRenderer():setState(0)
        self.nodes.Panel_effect:removeAllChildren()
        local effect = GameEffect.createEffect(self,4, 13, nil, nil, false, true)
        effect:setPosition(cc.p(self.nodes.Panel_effect:getContentSize().width / 2, self.nodes.Panel_effect:getContentSize().height / 2))
        effect:setAnimation(0,"animation",true)
        effect:addTo(self.nodes.Panel_effect)
    --    Panel_effect
    end
    local args = {
        parentUI = self, -- 父节点
        listView = self.nodes.ListView_reward, -- 列表
        num = 1, --每行多少列
        datas = self.listAward, --所有数据
        item = self.nodes.Panel_reward, -- 需要多次创建的控件
        updateFunc = handler(self,self.updateItem2), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
        maxNum = #self.listAward, --最大数据  应该跟datas 长度 一样
        itemAction = nil, -- 控件效果 有默认的
        parentLayer = nil, -- 默认参数 可以不传
        boder = nil, -- 默认参数 可以不传 会自动计算
        index = nil, -- 默认参数 可以不传 默认从1 开始
        haveAction = nil, -- 是否要动画
        showNum = 6 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
    }
    g_createListViewItemNew(args)
end

function UIActivityUpGift:updateItem2( item )
    if not item then
        return 
    end

    local data = item.data
    local Text_rule = g_seekWidgetByName(item,"Text_rule")
    local Text_rate = g_seekWidgetByName(item,"Text_rate")
    local ListView_rewards = g_seekWidgetByName(item,"ListView_rewards")
    local Button_go = g_seekWidgetByName(item,"Button_go",handler(self,self.goTo))
    local Button_get = g_seekWidgetByName(item,"Button_get",handler(self,self.getReward))
    local Text_go = g_seekWidgetByName(item,"Text_go")
    local Text_get = g_seekWidgetByName(item,"Text_get")
    Button_go.data = data
    Button_get.index = item.data.index

    Text_rule:setString(data.describe)
    ListView_rewards:removeAllChildren()
    for i,v in ipairs(data.cost) do
        local item = self.Panel_big:clone()
        local panle_good = g_seekWidgetByName(item,"Panel_good")
        local Image_1 = g_seekWidgetByName(item,"Image_1")
        local nitem = G_ItemAll:icon({configid = v.configid,netData = v})
        g_showItemTips(item,{configid = v.configid})
        panle_good:addChild(nitem)
        if self.awardBigBox.progress == 0 then
            nitem:show_Image_lock()
            -- g_seekWidgetByName(nitem,"Image_lock_0"):show()
        end
        ListView_rewards:pushBackCustomItem(item)
    end
    for i,v in ipairs(data.award) do
        local item = self.Panel_big:clone()
        local panle_good = g_seekWidgetByName(item,"Panel_good")
        local Image_1 = g_seekWidgetByName(item,"Image_1"):hide()
        local nitem = G_ItemAll:icon({configid = v.configid,netData = v})
        g_showItemTips(item,{configid = v.configid})
        panle_good:addChild(nitem)
        ListView_rewards:pushBackCustomItem(item)
    end
    Text_rate:setString(string.format(g_getStrById(1262), item.data.progress.."/".. item.data.condition[1]))

    if data.rewardstatus ~= 0  then
        g_gray(Button_get)
        Button_go:hide()
        Text_get:setString(g_getStrById(561))
    else
        if data.progress >= data.condition[1] then
            Button_go:hide()
            Button_get:show()
            -- Text_go:setString(g_getStrById(561))
            -- g_gray(Button_go)
        else
            Button_go:show()
            Button_get:hide()
        end
    end


end

function UIActivityUpGift:goTo( sender )
    g_checkActivityOpenJump(sender.data.ruletype)
end
function UIActivityUpGift:getReward( sender )
    self.notdraw = true
    local reader = activity_pb.MSG_ACTIVITY_ONREWARD_REQ()
	reader.gmid = self.reader.gmid
	reader.index = sender.index
	reader.count = 1
	NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_ONREWARD_REQ, reader)
end
function UIActivityUpGift:sortData( ... )
    for i,v in ipairs(self.listAward) do
        if v.rewardstatus ~= 0 then
            v.sort = 1000
            self.boxCount = self.boxCount + v.cost[1].count
        else        
            if  v.condition[1]  <= v.progress  then    
                v.sort = 10
            else
                v.sort = 100
            end    
        end
    end
    table.sort( self.listAward, function ( a,b )
        return g_sort_table_min(a,b,{"sort","index"})
    end )
end
function UIActivityUpGift:lookBox( sender )
    local data = {}
    if sender.index == 1 then
        -- local drop = g_tabSrc("TAB_Item",self.listAward.award[1].configid,"DropID")
        -- data = g_getRewardByDropId(drop)
        data = self.leftBox
    else
        -- local drop = g_tabSrc("TAB_Item",self.listAward.cost[1].configid,"DropID")
        -- data = g_getRewardByDropId(drop)
        data = self.rightBox
    end
    g_openDlgWithName("UIActivityUpGiftPreview",nil,{data,sender.index,self.awardBigBox.progress})
end

function UIActivityUpGift:boxUp(  )
    g_openDlgWithName("UIActivityUpGiftNow",nil,{left = self.leftBox,right = self.rightBox,payData = self.payData,gmid = self.data.gmid,jihuo = self.awardBigBox.progress})
end

function UIActivityUpGift:update()
	local str,senconds = g_getTimeLoadString(self.data.endtime)
	self.nodes.Text_time:setString(str)
end

function UIActivityUpGift:openRule( ... )
    g_openDlgWithName("UIRule",DlgManager._border,{nil,self.reader.des})
end

function UIActivityUpGift:onMessage( msgId,reader )
    if msgId == msg_pb.MSGID_ACTIVITY_ONREWARD_RESP then
        if reader.returncode == 0 then
          
            for i,v in ipairs(self.data.rule) do
                if v.index == reader.index then
                    v.progress = v.progress + 1
                    if v.ruletype == 1002 then
                        v.rewardstatus = 1
                    end
                    break
                end
            end
            self.nodes.ListView_rally.datas = self.data.rule
            for i,v in ipairs(self.nodes.ListView_rally.cells) do
                if v ~= "nil" then
                    v.data = self.data.rule[i]
                end
                self:updateItem2(v)
            end
        end
	end
end
function UIActivityUpGift:onMessage(msgId,reader)
    if msgId == msg_pb.MSGID_ACTIVITY_ONREWARD_RESP then
        if reader.returncode == 0 then
            if reader.gmid == self.data.gmid then
                self.notdraw = false
                self:drawUI()
            end
        end
        
    elseif msgId == msg_pb.MSGID_ACTIVITY_OPERATION_RESP then
    end
end
return UIActivityUpGift