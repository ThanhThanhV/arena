local FixUIUtils = {}
local designSize = cc.size(720, 1280)
local screenSize = {}
local minScale;
local maxScale;
 
local xScale;
 
local yScale;
 
function FixUIUtils.init()
    screenSize = cc.Director:getInstance():getVisibleSize();
    xScale = designSize.width / screenSize.width;
    yScale = designSize.height / screenSize.height;
    minScale = math.min(screenSize.height/designSize.height, screenSize.width/designSize.width);
    maxScale = math.max(screenSize.height/designSize.height, screenSize.width/designSize.width);
    
    print("xScale = %f * xyScale = %f \n screenSize.width = %f * screenSize.height = %f \n",xScale, yScale, screenSize.width, screenSize.height);
 
end
 
--1、先适配layout层到屏幕大小
function FixUIUtils.setFixScale(node)
    local nodeX = node:getScaleX();
    local nodeY = node:getScaleY();
    print("setFixScale nodeX = %f * nodeX = %f \n",nodeX, nodeY);
    nodeX = nodeX * xScale;
    nodeY = nodeY * yScale;
    
    print("setFixScale nodeX = %f * nodeX = %f \n",nodeX, nodeY);
    node:setScaleX(nodeX);
    node:setScaleY(nodeY);
end
 
--屏幕宽、高分别和设计分辨率宽、高计算缩放因子，取较(大)者作为宽、高的缩放因子。
--适用于控件的缩放
function FixUIUtils.setScaleMax(node)
    local nodeX = node:getScaleX();
    local nodeY = node:getScaleY();
    print("setScaleMax nodeX = %f * nodeX = %f \n",nodeX, nodeY);
 
    nodeX = nodeX * maxScale;
    nodeY = nodeY * maxScale;
    print("setScaleMax nodeX = %f * nodeX = %f \n",nodeX, nodeY);
 
    node:setScaleX(nodeX);
    node:setScaleY(nodeY);
end
 
--屏幕宽、高分别和设计分辨率宽、高计算缩放因子，取较(小)者作为宽、高的缩放因子。
--适用于背景的缩放
function FixUIUtils.setScaleMin(node)
    local nodeX = node:getScaleX();
    local nodeY = node:getScaleY();
    print("setScaleMin nodeX = %f * nodeX = %f \n",nodeX, nodeY);
 
    nodeX = nodeX * minScale;
    nodeY = nodeY * minScale;
    print("setScaleMin nodeX = %f * nodeX = %f \n",nodeX, nodeY);
 
    node:setScaleX(nodeX);
    node:setScaleY(nodeY);
end
 
 
function FixUIUtils.setRootNodewithFIXED(node)
    local moveX = (designSize.width - screenSize.width);
    local moveY = (designSize.height - screenSize.height);
    node:setPosition(cc.p(-moveX ,-moveY));
end
 
function FixUIUtils.fixScene(node)
    FixUIUtils.fixUI(node);
    FixUIUtils.setRootNodewithFIXED(node);
end
 
 
function FixUIUtils.fixUI(node)
    local ChildrenList = node:getChildren();
    
    for i,child in ipairs(ChildrenList) do
        FixUIUtils.setScaleMin(child);
    end
end


return FixUIUtils