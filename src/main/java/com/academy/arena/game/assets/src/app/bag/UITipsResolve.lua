local UITipsResolve = class("UITipsResolve",UIBase)

function UITipsResolve:onInit()
    self.csbPath = "res/ccs/UITipsResolve.csb"
	self:createNode()
    self._type = self._args._type
    self.data = self._args.data
    self.spaceHero = self._args.spaceHero
    self.spaceData = self._args.spaceData
    dump(self._args)
    self.returnHeromat = self._args.returnHeromat
    self._type = self._args._type
    -- dump(self.data)
    
    self.num = self._args.num or 1
	self.Panel_touch = g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
	self.Button_Close = g_seekWidgetByName(self._root,"Button_Close",handler(self,self.close))
	self.Button_Sure = g_seekWidgetByName(self._root,"Button_Sure",handler(self,self.sureAgain))
	self.Text_des = g_seekWidgetByName(self._root,"Text_des")
	self.Text_sure = g_seekWidgetByName(self._root,"Text_sure")
	self.Text_sure:setString(g_getStrById(73))
	self.Text_cancle = g_seekWidgetByName(self._root,"Text_cancle")
	self.Text_title = g_seekWidgetByName(self._root,"Text_title")
	self.Text_close = g_seekWidgetByName(self._root,"Text_close")
	self.Text_close:setString(g_getStrById(74))
	self.Text_num = g_seekWidgetByName(self._root,"Text_num")
	self.Text_func_des = g_seekWidgetByName(self._root,"Text_func_des")
	self.Image_res_icon = g_seekWidgetByName(self._root,"Image_res_icon")
	self.Text_no_notice = g_seekWidgetByName(self._root,"Text_no_notice")
	self.Text_tips = g_seekWidgetByName(self._root,"Text_tips")
    self.ListView_1 = g_seekWidgetByName(self._root,"ListView_1")
    self.ListView_3 = g_seekWidgetByName(self._root,"ListView_3")
    -- self._actions:play("window_open",false)
    if self.data then
        self.itemData = g_tab("TAB_Item",self.data.configid)
        local str = string.format( g_getStrById(1654),self.num,self.itemData .s_Name )
        g_createRichLabelByCopy(self.Text_tips,str)
        self.ListView_3:hide()
    else
        self.ListView_1:hide()
        -- local str = string.format( g_getStrById(1668),self.num,self.itemData .s_Name )
        -- g_createRichLabelByCopy(self.Text_tips,str)
    table.sort( self.returnHeromat,function(a,b)
        -- return g_sort_table_max(a,b,{})
        return g_tab("TAB_Item",a.configid,"Quality") >g_tab("TAB_Item",b.configid,"Quality")
    end)
        if self._type == 1 then
            self.Text_tips:setString(g_getStrById(1668))
        else
            self.Text_tips:setString(g_getStrById(1750))    
        end
        
    end
   

    self.Panel_item_show = g_seekWidgetByName(self._root,"Panel_item_show")
    
    if self.data then
        local layout = nil
        local num = 3
        local boder = 0 
        local margin = self.ListView_1:getItemsMargin()
        local allMargin = (#self.itemData.u_Decompose - 1)*margin
        boder = (self.ListView_1:getContentSize().width - allMargin - self.Panel_item_show:getContentSize().width*#self.itemData.u_Decompose)/2
        if #self.itemData.u_Decompose  <=3 then
            for i,v in ipairs(self.itemData.u_Decompose) do
                
                local goodsInfo = g_tab("TAB_Item",  v[1])
                local item = self.Panel_item_show:clone()
                local data = {}
                data.configid = v[1]
                data.count = v[2]
                -- g_creatItem(nil, item, v.configid)
                local nitem =  G_ItemAll:icon({configid = v[1],netData = {count = data.count * self.num}})
                item:addChild(nitem)
                g_showItemTips(item,{configid = v[1]})
                if not layout then
                    layout = ccui.Layout:create()
                    layout:setContentSize(self.ListView_1:getContentSize().width,self.Panel_item_show:getContentSize().height)
                    self.ListView_1:addChild(layout)
                end
                layout:addChild(item)
                local x = (i-1)*(item:getContentSize().width + margin +20) + boder
                item:setPosition(cc.p(x,0))
            end	
        else
            g_createListViewItemWidth(self,self.ListView_1,1,self.itemData.u_Decompose,self.Panel_item_show,handler(self,self.updateItem),#self.itemData.u_Decompose)
        end
    else
        -- if #self.returnHeromat  <=3 then
        --     for i,v in ipairs(self.returnHeromat) do
                
        --         local goodsInfo = g_tab("TAB_Item",  v[1])
        --         local item = self.Panel_item_show:clone()
        --         -- local data = {}
        --         -- data.configid = v[1]
        --         -- data.count = v[2]
        --         -- g_creatItem(nil, item, v.configid)
        --         local nitem =  G_ItemAll:icon({configid = v.configid,netData = v})
        --         item:addChild(nitem)
        --         g_showItemTips(item,{configid =v.configid})
        --         if not layout then
        --             layout = ccui.Layout:create()
        --             layout:setContentSize(self.ListView_1:getContentSize().width,self.Panel_item_show:getContentSize().height)
        --             self.ListView_1:addChild(layout)
        --         end
        --         layout:addChild(item)
        --         local x = (i-1)*(item:getContentSize().width + margin +20) + boder
        --         item:setPosition(cc.p(x,0))
        --     end	
        -- else
            dump(self.returnHeromat)
            g_createListViewItem(self,self.ListView_3,5,self.returnHeromat,self.Panel_item_show,handler(self,self.updateItem2),#self.returnHeromat)
        -- end
    end

end

function UITipsResolve:updateItem2(item)
    local nitem = G_ItemAll:icon({configid = item.data.configid,netData ={count = item.data.count * self.num , star = item.data.star, skinid = item.data.skinid}})
    
	g_showItemTips(item,{configid = item.data.configid,star = item.data.star, netData = {skinid = item.data.skinid} })
	item:addChild(nitem)
end

function UITipsResolve:updateItem(item)
	local nitem = G_ItemAll:icon({configid = item.data.configid,netData = {count = item.data.count * self.num}})
	g_showItemTips(item,{configid = item.data.configid})
	item:addChild(nitem)
end

function UITipsResolve:sureAgain(  )

    if self._type then
        if self._type == 1 then
            local str = string.format(g_getStrById(1669),g_tab("TAB_Item",self.spaceData.u_Cost[1],"s_Name"),self.spaceData.u_Cost[2])
            if self._args.ifFree then
                str = string.format(g_getStrById(1669),g_tab("TAB_Item",self.spaceData.u_Cost[1],"s_Name"),0)
            end
            g_openDlgWithName("UISureAgain"):setData(str,function ()
                dump(self._args.ifFree)
                if self._args.ifFree then
                    local reader = hero_pb.MSG_HERO_BEREBORN_REQ()
                    reader.heroid = self.spaceHero.id
                    NetWorkManager.sendMsg(msg_pb.MSGID_HERO_BEREBORN_REQ,reader)
                else
                    if ItemCache.getItemCount(self.spaceData.u_Cost[1]) >= self.spaceData.u_Cost[2] then
                        local reader = hero_pb.MSG_HERO_BEREBORN_REQ()
                        reader.heroid = self.spaceHero.id
                        NetWorkManager.sendMsg(msg_pb.MSGID_HERO_BEREBORN_REQ,reader)
                    else
                        g_showItemNotEnough(self.spaceData.u_Cost[1])
                    end
                end
                
               
            end)
        else
            local str = string.format(g_getStrById(1669),g_tab("TAB_Item",self.spaceData.u_Cost[1],"s_Name"),self.spaceData.u_Cost[2])
            if self._args.ifFree then
                str = string.format(g_getStrById(1669),g_tab("TAB_Item",self.spaceData.u_Cost[1],"s_Name"),0)
            end
            g_openDlgWithName("UISureAgain"):setData(str,function ()
                -- local reader = hero_pb.MSG_HERO_BEREBORN_REQ()
                -- reader.heroid = self.spaceHero.id
                -- NetWorkManager.sendMsg(msg_pb.MSGID_HERO_BEREBORN_REQ,reader)
                if self._args.ifFree then
                    if self._type == 3 then
                        g_manager:find("UIBackOff"):heroReturnEff()
                    else
                        local reader = hero_pb.MSG_HERO_BEREBORN_REQ()
                        reader.heroid = self.spaceHero.id
                        NetWorkManager.sendMsg(msg_pb.MSGID_HERO_BEREBORN_REQ,reader)    
                    end
                else
                    if ItemCache.getItemCount(self.spaceData.u_Cost[1])< self.spaceData.u_Cost[2] then
                        g_showItemNotEnough(self.spaceData.u_Cost[1])
                        return 
                    end
                    if self._type == 3 then
                        g_manager:find("UIBackOff"):heroReturnEff()
                    else
                        local reader = hero_pb.MSG_HERO_BEREBORN_REQ()
                        reader.heroid = self.spaceHero.id
                        NetWorkManager.sendMsg(msg_pb.MSGID_HERO_BEREBORN_REQ,reader)    
                    end
                end
                
                -- 

                
            end)    
        end
        
    else
        local reader = item_pb.MSG_ITEM_RESOLVE_REQ()
        reader.itemid = self.data.data.id
        reader.count = self.num 
        NetWorkManager.sendMsg(msg_pb.MSGID_ITEM_RESOLVE_REQ,reader) 
    end

   
end
function UITipsResolve:onMessage(msgId,reader)
    if msgId == msg_pb.MSGID_ITEM_RESOLVE_RESP then
        if reader.returncode == 0 then
            g_award(reader)
            self:close()
        end 
    elseif msgId == msg_pb.MSGID_HERO_BEREBORN_RESP then
        if reader.returncode == 0 then
            self:close()
        end  
    end
end

return UITipsResolve