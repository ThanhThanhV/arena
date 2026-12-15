local UIMagicSeal = class("UIMagicSeal",UIBase)

function UIMagicSeal:onInit( ... )
    self.csbPath = "res/ccs/UIMagicSeal.csb"
    self:createNode()
    self.data = self._args
    g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
    -- local data = LocalData.getArtifactData(self.data.configid,self.data.lv)
    dump(self.data)
    g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_39.png",self)
    self.ListView_magic_ob_att = g_seekWidgetByName(self._root,"ListView_magic_ob_att")
    self.Button_minus = g_seekWidgetByName(self._root,"Button_minus",handler(self,self.itemNumReduce))
    self.Button_add = g_seekWidgetByName(self._root,"Button_add",handler(self,self.itemNumAdd))
    self.Button_max = g_seekWidgetByName(self._root,"Button_max",handler(self,self.itemNumMax))
    self.Button_use = g_seekWidgetByName(self._root,"Button_use",handler(self,self.buyItem))
    -- self.Button_slippage = g_seekWidgetByName(self._root,"Button_slippage")
    self.Panel_slippage = g_seekWidgetByName(self._root,"Image_slippage_bg")
    self.LoadingBar_slippage = g_seekWidgetByName(self._root,"LoadingBar_slippage")
    self.Panel_magic_ob_att = g_seekWidgetByName(self._root,"Panel_magic_ob_att")
    self.Text_number = g_seekWidgetByName(self._root,"Text_number")
    self.Text_been_used = g_seekWidgetByName(self._root,"Text_been_used")
    -- local size = self.Button_slippage:getContentSize()
    -- local iWidth = self.Panel_slippage:getContentSize().width/self.maxNum
    self.buyNum = 1
    self.magicData = {}
    for i,v in ipairs(g_tabSrc("TAB_ArtifactUpgrade")) do
        if v.Lv == self.data.lv then
            self.magicData = v
        end
    end
    
    self.maxNum = self.magicData.MaxSealNumber
    dump(self.magicData)
    self.Text_been_used:setString(g_getStrById(574)..string.format(g_getStrById(1264),self.data.sealcount,self.maxNum))

    self.Panel_item = g_seekWidgetByName(self._root,"Panel_item")
    self.nodes.TextField_number:setTouchEnabled(false)
    -- self.nodes.TextField_number:addEventListener(function(sender, eventType)
    --     print(eventType)
    --     local event = {}
    --     if eventType == 0 then
    --         self.Text_number:hide()
    --     elseif eventType == 1 then
    --         self.Text_number:show()
    --         self:checkNum()
    --     end
    -- end)
    
    g_showItemTips(self.Panel_item,{configid = 1024})
    self:setAtt()
    self:upDateNum()
    -- self:itemNumMax()
    if self.cointNum >= self.maxNum - self.data.sealcount then
        self.buyNum = self.maxNum - self.data.sealcount
    else
        self.buyNum = self.cointNum
    end
    self.maxcanuse = math.min(self.maxNum - self.data.sealcount, self.cointNum)
    self.Text_number:setString(self.buyNum)
end

function UIMagicSeal:setNum()
    print(self.buyNum)
    if self.maxNum == 0 then
        self.buyNum = 0
    end
    self.Text_number:setString(self.buyNum)
end

function UIMagicSeal:checkNum()
    self.buyNum = self.nodes.TextField_number:getString()
    
    local strlen = string.len(self.buyNum)
    for i=1,strlen do
        local _b = string.byte(self.buyNum, i)
        if _b < 48 or _b > 58 then
            g_showListTips(904)
            self.buyNum = 1
            self.nodes.TextField_number:setString("")
            self:setNum()
            return 
        end
    end
    if g_isHaveSpecialCharacters(self.buyNum) then
        return 
    end
    if tonumber(self.buyNum) and tonumber(self.buyNum) == 0 then
        self.buyNum = 1
        g_showTipsById(1100)
    end
    if tonumber(self.buyNum) then
        self.buyNum = tonumber(self.buyNum)
        if self.buyNum > self.maxcanuse then
            self.buyNum = self.maxcanuse
            g_showTipsById(1101)
        end
    else
        self.buyNum = 0    
    end
    self.nodes.TextField_number:setString("")
    self.Text_number:setString(self.buyNum)
    self:setNum()
end

function UIMagicSeal:buyItem()
    -- MSGID_ARTIFACT_SEAL_REQ
    if self.data.sealcount >= self.maxNum or self.maxNum - self.data.sealcount == 0 then
        g_showTipsById(1913)
        return
    end
    if ItemCache.getItemCount(1024) < 1 then
        g_showTipsById(1912)
        self:close()
        return 
    end
    if self.buyNum <= 0 then
        g_showTipsById(1917)
        return 
    end
    print("+++++++++")
    local reader = artifact_pb.MSG_ARTIFACT_SEAL_REQ() 
	reader.configid = self.data.configid
    reader.num = self.buyNum
	NetWorkManager.sendMsg(msg_pb.MSGID_ARTIFACT_SEAL_REQ,reader)
end

function UIMagicSeal:setAtt()
    self.ListView_magic_ob_att:removeAllChildren()
    local data = g_tab("TAB_Item",1024,"u_AttributeID")
    for i,v in ipairs(data) do
        local item = self.Panel_magic_ob_att:clone()
        local Image_magic_att_icon = g_seekWidgetByName(item,"Image_magic_att_icon")
        local Text_magic_att = g_seekWidgetByName(item,"Text_magic_att")
        g_loadTextureByCode(Image_magic_att_icon,"res/icon/UIAttribute/attribute_"..g_tab("TAB_Attribute",v[1],"Icon")..".png",self)
        local att  = g_tab("TAB_Attribute",v[1])
        Text_magic_att:setString(att.s_Describe)
        local str = ""
        if att.Percent == 2 then
            str = "+".. (v[2]/100 *self.data.sealcount) .."%"
        else
            str = "+"..(v[2]  *self.data.sealcount)
        end
        Text_magic_att:setString(string.format("%s:%s",g_tab("TAB_Attribute",v[1],"s_Describe"),str))
        self.ListView_magic_ob_att:pushBackCustomItem(item)
    end
end

function UIMagicSeal:setBarPercent()
    local iWidth = self.Panel_slippage:getContentSize().width/self.maxNum
    print(self.buyNum,self.maxNum)
    self.LoadingBar_slippage:setPercent(100*self.buyNum/self.maxNum)
    self.Button_slippage:setPositionX(self.Button_minus:getPositionX() +iWidth*self.buyNum + self.Button_minus:getContentSize().width/2  )

end

function UIMagicSeal:onMessage(msgid, reader)
	if msgid == msg_pb.MSGID_ARTIFACT_SEAL_RESP then
		printLog(reader)
		if reader.returncode == 0 then
            HeroCache.updateInfos(reader.hero)
            for i,v in ipairs(ArtifactCache.updateArtifact(reader)) do
                if v.configid == self.data.configid then
                    self.data = v 
                end
            end
            g_showTipsById(578)
			self:setAtt()
            self.Text_been_used:setString(g_getStrById(574)..string.format(g_getStrById(1264),self.data.sealcount,self.magicData.MaxSealNumber))
            self:upDateNum()
            if self.cointNum >= self.maxNum - self.data.sealcount then
                self.buyNum = self.maxNum - self.data.sealcount
            else
                self.buyNum = self.cointNum
            end
            self.Text_number:setString(self.buyNum)
		end
	end
end

function UIMagicSeal:upDateNum()
    self.cointNum = ItemCache.getItemCount(1024)
    local nitem = G_ItemAll:icon({configid = 1024})
    self.Panel_item:removeAllChildren()
    self.Panel_item:addChild(nitem)
    -- print("_+_+_+_+_+_+_+_+_+_+_+_+_",self.cointNum)
    -- self:setBarPercent()
    if self.maxNum - self.data.sealcount == 0 or self.cointNum == 0 then
        self.Button_max:setBright(false)
        self.Button_add:setBright(false)
        self.Button_minus:setBright(false)
    end
end

function UIMagicSeal:getData( lv )
    for i,v in ipairs(g_tabSrc("TAB_ArtifactUpgrade")) do
        if self.data.configid == v.ArtifactID and v.Lv == lv then
            return v
        end
    end
end

function UIMagicSeal:itemNumReduce()
    if self.maxNum - self.data.sealcount == 0 then
        g_showTipsById(1913)
        return
    end
    if self.buyNum > 1 then
        self.buyNum = self.buyNum - 1
    end
    -- self:upDateNum()
    self.Text_number:setString(self.buyNum)
end

function UIMagicSeal:itemNumAdd()
    if self.maxNum - self.data.sealcount == 0 then
        g_showTipsById(1913)
        return
    end
    self.buyNum = self.buyNum + 1
    if self.buyNum > self.cointNum then
        self.buyNum = self.cointNum
    end
    if self.buyNum >= self.maxNum - self.data.sealcount and self.buyNum <= self.cointNum then
        self.buyNum = self.maxNum - self.data.sealcount
    end
    -- self:upDateNum()
    self.Text_number:setString(self.buyNum)
end

function UIMagicSeal:itemNumMax()
    if self.maxNum - self.data.sealcount == 0 then
        g_showTipsById(1913)
        return
    end
    if self.cointNum >= self.maxNum - self.data.sealcount then
        self.buyNum = self.maxNum - self.data.sealcount
    else
        self.buyNum = self.cointNum
    end

    -- self:upDateNum()
    self.Text_number:setString(self.buyNum)
end

return UIMagicSeal