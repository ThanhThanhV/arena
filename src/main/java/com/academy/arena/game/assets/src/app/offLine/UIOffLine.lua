--
-- Created by IntelliJ IDEA.
-- User: Administrator
-- Date: 2020/6/10 0010
-- Time: 下午 6:59
-- To change this template use File | Settings | File Templates.
--

--离线奖励

local UIOffLine = class("UIOffLine",UIBase)

function UIOffLine:onInit()
    --csb路径
    self.csbPath = "res/ccs/UIOffLine.csb"
    self:createNode()
    self.num = 888
    g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.closeUI))
    g_seekWidgetByName(self._root,"Button_Watch",handler(self,self.video))

    self.Text_num = g_seekWidgetByName(self._root,"Text_num")
    self.Text_num:setString(self.num)
end

--看视频回调+3倍金币
function UIOffLine:video()
    self:close()
end

function UIOffLine:closeUI()
    self:close()
end

return UIOffLine

