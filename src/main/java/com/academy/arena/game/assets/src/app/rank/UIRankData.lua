local UIRankData = class("UIRankData")

function UIRankData:ctor()
    self.levelData = {}
    self.swardData = {}
    self.mainData = {}
end

function UIRankData:getInstance()
    if self.instance == nil then
        self.instance = UIRankData.new()
    end
    return self.instance
end

function UIRankData:getLevelData( ... )
    return self.levelData
end

function UIRankData:getSwardData( ... )
    return self.swardData
end

function UIRankData:getMainData( ... )
    return self.mainData
end

function UIRankData:rename(name)
    
end

return UIRankData