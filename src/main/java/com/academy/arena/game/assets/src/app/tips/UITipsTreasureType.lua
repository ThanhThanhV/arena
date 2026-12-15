local UITipsTreasureType = class("UITipsTreasureType",UIBase)

function UITipsTreasureType:onInit( ... )
    self.csbPath = "res/ccs/UITipsTreasureType.csb"
    self:createNode()
    g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))

    self.data = self._args.att
    dump(self.data)
    self.pos = self._args.pos
    self.ListView_1 = g_seekWidgetByName(self._root,"ListView_1")
    for i,v in ipairs(self.data[1]) do
        local data = g_tab("TAB_TreasureRandomAtt",v)
        local attdata = g_tab("TAB_Attribute",data.AttType)
        -- if i == 2 then
        --     dump(data)
        --     dump(attdata)
        -- end
        local Text_tre_data = self.nodes.Text_tre_data:clone()
        if attdata.Percent == 1 then
            Text_tre_data:setString(attdata.s_Describe..":"..data.AttMin.."~"..data.AttMax)
        else
            Text_tre_data:setString(attdata.s_Describe..":"..data.AttMin/100 .."%".."~"..data.AttMax/100 .."%")   
        end
        -- Text_tre_data:setString(attdata.s_Describe..":"..data.AttMin.."~"..data.AttMax)
        self.ListView_1:pushBackCustomItem(Text_tre_data)
    end
    self.ListView_1:setContentSize(self.ListView_1:getContentSize().width,self.nodes.Text_tre_data:getContentSize().height*(#self.data[1] ))
    self.nodes.Image_preview:setContentSize(self.nodes.Image_preview:getContentSize().width,self.nodes.Text_tre_data:getContentSize().height*(#self.data[1] + 1))
    self.nodes.Text_tre_data:setPositionY(self.nodes.Text_tre_data:getContentSize().height +self.ListView_1:getContentSize().height)
    self.ListView_1:setPositionY(self.nodes.ListView_1:getContentSize().height)
    self.nodes.Image_preview:setPosition(self.pos.x - self.nodes.Image_preview:getContentSize().width/2,self.pos.y -self.nodes.Image_preview:getContentSize().height/2 )
    -- self.pos
end

return UITipsTreasureType