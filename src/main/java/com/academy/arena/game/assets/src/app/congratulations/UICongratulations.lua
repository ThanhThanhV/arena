--
-- Created by IntelliJ IDEA.
-- User: Administrator
-- Date: 2020/6/9 0009
-- Time: 下午 6:03
-- To change this template use File | Settings | File Templates.
--
--恭喜获得界面
local UICongratulations = class("Congratulations",UIBase)

function UICongratulations:onInit()
    --csb路径
    if GAME_NAME == "xiyou" then
        self.csbPath = "res/ccs/UIObtainNew.csb"
    else
        self.csbPath = "res/ccs/UIObtain.csb"
    end
    self:createNode()
    --获得按钮事件
    self.Button_Get = g_seekWidgetByName(self._root,"Button_Get",handler(self,self.getGoods))
    --看视频获得物品事件
    self.Button_Bonus = g_seekWidgetByName(self._root,"Button_Bonus",handler(self,self.setVideoItem))
    --分享按钮事件
    self.Button_Share = g_seekWidgetByName(self._root,"Button_Share",handler(self,self.share))
    self.Button_Share:hide()


    self.ListView_reward = g_seekWidgetByName(self._root,"ListView_reward")
    self.Panel_hero_reward = g_seekWidgetByName(self._root,"Panel_hero_reward")
    self.Panel_item_reward = g_seekWidgetByName(self._root,"Panel_item_reward")
    self.Panel_warcraft_reward = g_seekWidgetByName(self._root,"Panel_warcraft_reward")
    self.Text_Bonus_des = g_seekWidgetByName(self._root,"Text_Bonus_des")
    if self:getVideoTimes() >= 5 then
        --todo 视频按钮置灰
        self.Button_Bonus:setBright(false)
    end
    local des = self.Text_Bonus_des:getString()
    self.Text_Bonus_des:setString(string.format(des,self:getVideoTimes(),5))

    self.data = {
        {id = 0,num = 1,itemid = 10086,pinzhi = 0},
        {id = 1,num = 88,itemid = 89456,pinzhi = 0},
        {id = 0,num = 432,itemid = 10068,pinzhi = 1},
        {id = 1,num = 66,itemid = 10010,pinzhi = 0},
        {id = 0,num = 965,itemid = 10062 ,pinzhi = 2},
        {id = 2,num = 1,itemid = 10086,pinzhi = 0},
        {id = 1,num = 88,itemid = 89456,pinzhi = 0},
        {id = 0,num = 432,itemid = 10068,pinzhi = 3},
        {id = 1,num = 66,itemid = 10010,pinzhi = 0},
        {id = 2,num = 1,itemid = 10086,pinzhi = 0},
        {id = 1,num = 88,itemid = 89456,pinzhi = 0},
        {id = 0,num = 432,itemid = 10068,pinzhi = 2},
        {id = 1,num = 66,itemid = 10010,pinzhi = 0},
        {id = 2,num = 965,itemid = 10062,pinzhi = 0}
    }
    --分享按钮只有橙色才显示
    for i = 1,#self.data do
        if self.data[i].id ==0 and self.data[i].pinzhi == 3 then
            self.Button_Share:hide()
            break
        end
    end

    self:setListView()
end

--获得物品
function UICongratulations:getGoods()
    --todo 获得物品+-操作
    self:close()
    g_openDlgWithName("UIMainHome")
end

--看视频
function UICongratulations:video()

end

--分享
function UICongratulations:share()

end

--获得看视频加物品次数
function UICongratulations:setVideoTimes()
    local times = GameUserDefault.getDayCache("videoTimes")
    dump(times,"222222")
    local t
    if not times or times == "" then
        t = 0
    else
        t = times.times
    end
    return t
end

--获得看视频次数
function UICongratulations:getVideoTimes()
    self.videoTimes = self:setVideoTimes()
    return self.videoTimes
end

--设置listview内容
function UICongratulations:setListView()
    self.ListView_reward:removeAllChildren()
    local layout = nil
    self.cells = {}

    local num = 3
    if #self.data > 9 then
        num = 4
        self.Panel_hero_reward:setScale(0.8)
        self.Panel_item_reward:setScale(0.8)
        self.Panel_warcraft_reward:setScale(0.8)
    end
    local boder = 0
    self.itemData = {}
    local itemWidth = self.Panel_hero_reward:getContentSize().width
    local itemHeight = self.Panel_hero_reward:getContentSize().height
    local listViewWidth = self.ListView_reward:getContentSize().width

    for i = 1 ,#self.data do
        local item
        if self.data[i].id == 0 then
            item = self.Panel_hero_reward:clone()
        elseif self.data[i].id == 1 then
            item = self.Panel_item_reward:clone()
        elseif self.data[i].id == 2 then
            item = self.Panel_warcraft_reward:clone()
        end
        if boder == 0 then
            boder = (listViewWidth - num*itemWidth) / (num )
        end

        if i % num  == 1 then
            layout = ccui.Layout:create()
            layout:setContentSize(listViewWidth,itemHeight)
        end

        local index = i%num
        if i % num == 0 then
            index = num
        end

        local addX = (itemWidth - item:getContentSize().width)/2 - 1
        local addY = (itemHeight - item:getContentSize().height)/2 + 1
        item:setPosition((index-1)*(itemWidth+ boder )+ addX,addY)
        layout:addChild(item)
        if not layout:getParent() then
            self.ListView_reward:pushBackCustomItem(layout)
        end
--        g_creatItem(nil, item,self.data)
    end
end

-- 视频回调 获得物品加入显示
function UICongratulations:setVideoItem()
    --todo 按钮置灰
    self.Button_Bonus:setBright(false)
    --设置视频次数缓存
    local videoTimes = self:getVideoTimes()
    videoTimes = videoTimes + 1
    if videoTimes >= 5 then
        videoTimes =5
    end
    local videoData = {
        times = videoTimes
    }
    GameUserDefault.setDayCache("videoTimes",videoData)

    --增加物品
    local videoItems ={
        {id = 1,num = 1,itemid = 10086 }
    }
    for i = 1,#videoItems do
        table.insert(self.data,videoItems[i])
    end

    self:setListView()

end
return UICongratulations

