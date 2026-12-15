
-- 0 - disable debug info, 1 - less debug info, 2 - verbose debug info
DEBUG = 0

-- use framework, will disable all deprecated API, false - use legacy API
CC_USE_FRAMEWORK = true

-- show FPS on screen
CC_SHOW_FPS = false

-- disable create unexpected global variable
CC_DISABLE_GLOBAL = false

-- for module display
CC_DESIGN_RESOLUTION = {
    width = 720,
    height = 1280,
    autoscale = "FIXED_HEIGHT",
    callback = function(framesize)
        local ratio = framesize.width / framesize.height
        if ratio <= 0.51 then
            -- iPad 768*1024(1536*2048) is 4:3 screen
            return {autoscale = "FIXED_WIDTH"}
        end
    end
}

NO_PRINT_LOG = false

NOT_SHOW_PRINTINFO = false

NO_OPEN_LEVEL = false

IOS_CHECK_PACK_VERSION = 101

FAXINGNAME = "moya" --legu


CONNECT_IP_ADDRESS = "http://162.62.133.149"  -- 192.168.0.55
CONNECT_IP_ADDRESS_D = "http://162.62.133.149"  -- 192.168.0.55
CONNECT_PPORTR_ADDRESS_D = "10003"  -- 192.168.0.55

sdk_ip_address = "http://162.62.133.149"

console_ip_address = "http://162.62.133.149"

console_ip_notice_address = "http://162.62.133.149"  --公告  http://t.198274.com

CONNECT_HTTP_IP_ADDRESS = "http://162.62.133.149"  --公告


AESKEY = "1234567890123456"
            

PACKAGE_NAME = "com.fzjx.veubt"