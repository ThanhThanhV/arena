local UIRun = class("UIRun",UIBase)

function UIRun:onInit( ... )
    self.csbPath = "res/ccs/UIRun.csb"
	self:createNode()
    self.ScrollView_hook = g_seekWidgetByName(self._root,"ScrollView_hook")
    self.map=cc.TMXTiledMap:create("res/maps/file/1001.tmx")
	self.ScrollView_hook:addChild(self.map)
    local mapSize = self.map:getContentSize()
	self.ScrollView_hook:getInnerContainer():setContentSize(mapSize)
    self._rate=1.8
    self.hero = GameEffect.createEffect(self,3,g_Modelid(g_player.modelid),nil,nil,false)
	self.map:addChild(self.hero)
	self.hero:setPosition(100,100)
	self.hero:setScale(0.3)
    local s=self.map:getTileSize()
    self._tileSize=cc.size(s.width,s.height)
    -- self.map:setTouchEnabled(true)
    self.touchListener = cc.EventListenerTouchOneByOne:create()
    self.touchListener:registerScriptHandler(handler(self,self.touchBeginFunc),cc.Handler.EVENT_TOUCH_BEGAN )
    self.touchListener:registerScriptHandler(handler(self,self.touchMoveFunc),cc.Handler.EVENT_TOUCH_MOVED )
    self.touchListener:registerScriptHandler(handler(self,self.touchEndFunc),cc.Handler.EVENT_TOUCH_ENDED )
    -- self.touchListener:registerScriptHandler(handler(self, self.onTouchCancelFunc),cc.Handler.EVENT_TOUCH_CANCELLED )
	cc.Director:getInstance():getEventDispatcher():addEventListenerWithSceneGraphPriority(self.touchListener, self.map)
    -- local scrollSize = self.ScrollView_hook:getInnerContainerSize()
	-- local myPos = cc.p(self.hero:getPosition())
	-- local x = math.min(-myPos.x + display.width/2,0)
	-- local y = math.min(-myPos.y + display.height/2,0)
	-- x = math.max(x, -scrollSize.width + display.width)
	-- y = math.max(y, -scrollSize.height + display.height)
	-- self.ScrollView_hook:setInnerContainerPosition(cc.p(x,y))
end
function UIRun:touchBeginFunc(touch,_type)
	print("aaaaaqqqqqqq")
	return true
	
end

function UIRun:touchEndFunc(touch,_type)
	local touchlocation = touch:getLocation()
	dump(touchlocation)
	local touchsprite =  self.ScrollView_hook:convertToNodeSpace(touchlocation) 
	dump(touchsprite)
	local mpoint;
    local heroX,heroY = self.hero:getPosition()
    local x = 1
	if (fabs(touchlocation.x-touchsprite.x) > fabs(touchlocation.y-touchsprite.y)) then

		if (touchlocation.x > touchsprite.x) then
		
			mpoint = cc.p(touchsprite.x+32, touchsprite.y); 
		else
		
			mpoint = cc.p(touchsprite.x-32, touchsprite.y);	
        end
		

	else
	
		
		if (touchlocation.y > touchsprite.y) then
		
			mpoint = cc.p(touchsprite.x, touchsprite.y+32);	
		
		else 
		
			mpoint = cc.p(touchsprite.x, touchsprite.y-32);	
		
		
        end
    end    
	self.map:setSpritePoint(mpoint);
	local sp_point = self.hero :getPosition();
	self.map:setViewpointCenter(sp_point); 

end

function UIRun:touchMoveFunc(touch,_type)

end

function UIRun:setViewpointCenter( position)  
 
	local winSize = cc.Director:sharedDirector():getWinSize()
	local x = math.max(position.x, winSize.width / 2);  
	local y = math.max(position.y, winSize.height / 2);  
	x = math.min(x, (self.map:getMapSize().width* self.map:getTileSize().width) - winSize.width / 2);  
	y = math.min(y, (self.map:getMapSize().height* self.map:getTileSize().height)- winSize.height / 2);
 
	local acturalPosition = cc.p(x, y);  
 
	local centerView = cc.p(winSize.width / 2, winSize.height / 2);  
	local viewPoint = cc.pSub(centerView, acturalPosition);
	self.map:setPosition(viewPoint);
	
 
end

-- function UIRun:ani(sprite,pTile)
--     self.map:addChild(sprite, table.getn(self.map:getChildren()))
--     sprite:retain()
--     sprite:setPosition(self:tileToPixel(pTile))
--     sprite:setAnchorPoint(cc.p(0.5,0.5))

--     if sprite._name~=nil then
--         sprite._moveBoard:setTileMap(self)
--     end
-- end

-- function UIRun:tileToPixel(point)
--     --local pointMap=getRolePositionTable(self)
--     --point=cc.pSub(point,pointMap)
--     point.x =math.ceil(point.x / self._tileSize.width);
--     point.y = math.ceil((self._tileSize.height * self._mapSize.height
--         - point.y) /self._tileSize.height)
--     return point
-- end
-- function UIRun:isTileMovable(pTile)
--     if pTile.x >= self._mapSize.width or pTile.y >= self._mapSize.height then
--         return false
--     elseif self.map[pTile.x][pTile.y]==0 then
--         return false
--     else
--         return true
--     end
-- end

-- function UIRun:addSwordEffect(self,role,factor,callback)
--     local pTile=self.map:pixelToTile(getRolePositionTable(role))
--     local add=BaseDirection:getInstance():addWithDirection(factor,role._rotation)
--     pTile=cc.pAdd(pTile,add)
--     cclog(string.format("after added pTile(%f,%f)",pTile.x,pTile.y))
--     if self.map:isTileMovable(pTile)==false then
--         cclog("tilemap obstacle NA SwordEffect")
--         if callback then
--             callback()
--         end
--         return  --障碍物格点，不能释放技能
--     end
--     local sword=EffectManage:getInstance():trickEffectSword(callback)
--     self:addSprite(sword,pTile)
--     return pTile
-- end

-- function UIRun:removeAni(sprite)
--     self:removeChild(sprite)
-- end
return UIRun