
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

IOS_CHECK_PACK_VERSION = 1

-- CONNECT_IP_ADDRESS = "https://koudaiwangpai.heyouyi.com"  --222  208  106   ---115.159.82.246   ---192.168.0.222  47.92.71.45

-- sdk_ip_address = "https://koudaiwangpai.heyouyi.com"

-- console_ip_address = "https://koudaiwangpai.heyouyi.com"

-- console_ip_notice_address = "https://koudaiwangpai.heyouyi.com"  --公告


-- CONNECT_IP_ADDRESS = "https://kdwp.heyouyi.com"  --222  208  106   ---115.159.82.246   ---192.168.0.222  47.92.71.45   xinyou-res.sp.x7sy.cn 

-- sdk_ip_address = "https://kdwp.heyouyi.com"

-- console_ip_address = "https://kdwp.heyouyi.com"

-- console_ip_notice_address = "https://kdwp.heyouyi.com"  --公告


FAXINGNAME = "" --legu

-- DEBUG = 0
NO_PRINT_LOG = false

NOT_SHOW_PRINTINFO = false

NO_OPEN_LEVEL = false


SHOW_ERROR_LOG = true
-- CONNECT_IP_ADDRESS = "http://192.168.0.32"  -- 192.168.0.55
-- CONNECT_IP_ADDRESS_D = "http://192.168.0.32"  -- 192.168.0.55
-- CONNECT_PPORTR_ADDRESS_D = "10003"  -- 192.168.0.55

-- CONNECT_IP_ADDRESS = "http://192.168.0.32"  -- 192.168.0.55
-- CONNECT_IP_ADDRESS_D = "http://192.168.0.32"  -- 192.168.0.55
-- CONNECT_PPORTR_ADDRESS_D = "10003"  -- 192.168.0.55

-- sdk_ip_address = "http://192.168.0.32"

-- console_ip_address = "http://192.168.0.32"

-- console_ip_notice_address = "http://192.168.0.32"  --公告  http://t.198274.com

-- CONNECT_HTTP_IP_ADDRESS = "http://192.168.0.32"  --公告

CONNECT_IP_ADDRESS = "http://139.196.205.209"  -- 192.168.0.55
CONNECT_IP_ADDRESS_D = "http://139.196.205.209"  -- 192.168.0.55
CONNECT_PPORTR_ADDRESS_D = "10003"  -- 192.168.0.55

sdk_ip_address = "http://139.196.205.209"

console_ip_address = "http://139.196.205.209"

console_ip_notice_address = "http://139.196.205.209"  --公告  http://t.198274.com

CONNECT_HTTP_IP_ADDRESS = "http://139.196.205.209"  --公告


-- CONNECT_IP_ADDRESS = "http://192.168.0.232"  -- 192.168.0.55
-- CONNECT_IP_ADDRESS_D = "http://192.168.0.232"  -- 192.168.0.55
-- CONNECT_PPORTR_ADDRESS_D = "10003"  -- 192.168.0.55

-- sdk_ip_address = "http://192.168.0.232"

-- console_ip_address = "http://192.168.0.232"

-- console_ip_notice_address = "http://192.168.0.232:8181"  --公告  http://t.198274.com

-- CONNECT_HTTP_IP_ADDRESS = "http://192.168.0.232:8181"  --公告

-- waiwang
-- CONNECT_IP_ADDRESS = "http://116.62.106.45"  -- 192.168.0.55
-- CONNECT_IP_ADDRESS_D = "http://116.62.106.45"  -- 192.168.0.55
-- CONNECT_PPORTR_ADDRESS_D = "10003"  -- 192.168.0.55

-- sdk_ip_address = "http://116.62.106.45"

-- console_ip_address = "http://116.62.106.45"

-- console_ip_notice_address = "http://116.62.106.45"  --公告  http://t.198274.com

-- CONNECT_HTTP_IP_ADDRESS = "http://116.62.106.45"  --公告

--yunding   http://feuyuetaipingyang.jiahehuyu.com

FAXINGNAME = "yunding" --legu

-- -- DEBUG = 0

-- NO_PRINT_LOG = false

-- NOT_SHOW_PRINTINFO = false

-- NO_OPEN_LEVEL = false

-- CONNECT_IP_ADDRESS = "https://acemonkr.com"  -- 171.244.36.91

-- sdk_ip_address = "https://acemonkr.com"

-- console_ip_address = "https://acemonkr.com"

-- console_ip_notice_address = "https://acemonkr.com"  --公告


-- CONNECT_IP_ADDRESS = "https://xinyou-res.sp.x7sy.cn"  -- 171.244.36.91

-- sdk_ip_address = "https://xinyou-res.sp.x7sy.cn"

-- console_ip_address = "https://xinyou-res.sp.x7sy.cn"

-- console_ip_notice_address = "https://xinyou-res.sp.x7sy.cn"  --公告



-- CONNECT_IP_ADDRESS = "http://47.92.71.45"  -- 171.244.36.91

-- sdk_ip_address = "http://47.92.71.45"

-- console_ip_address = "http://47.92.71.45"

-- console_ip_notice_address = "http://47.92.71.45"  --公告

-- CONNECT_IP_ADDRESS = "https://gmpk.obt.vn"  -- 192.168.0.222--47.92.71.45

-- sdk_ip_address = "https://gmpk.obt.vn"

-- console_ip_address = "https://gmpk.obt.vn"

-- console_ip_notice_address = "https://gmpk.obt.vn"  --公告


AESKEY = "1234567890123456"
            

PACKAGE_NAME = "xywpxjlzhbb.kkrr"


