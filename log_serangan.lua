local ffi_ok, ffi = pcall(require, "ffi")
if ffi_ok then
    ffi.cdef[[
        typedef long time_t;
        typedef long suseconds_t;
        struct timeval { time_t tv_sec; suseconds_t tv_usec; };
        int gettimeofday(struct timeval *tv, void *tz);
    ]]
end

local counter = 1
local threads = {}

function setup(thread)
    thread:set("tid", counter)
    table.insert(threads, thread)
    counter = counter + 1
end

local req_count = 0
local log_file = nil
local tv = nil
local phase_tag = "P1"

function init(args)
    if args[1] then phase_tag = args[1] end
    if ffi_ok then tv = ffi.new("struct timeval") end
    local fname = string.format("/tmp/wrk_req_%s_t%d.csv", phase_tag, tid)
    log_file = io.open(fname, "w")
end

function request()
    req_count = req_count + 1
    local epoch
    if ffi_ok and tv then
        ffi.C.gettimeofday(tv, nil)
        epoch = string.format("%d.%06d", tonumber(tv.tv_sec), tonumber(tv.tv_usec))
    else
        epoch = string.format("%d.000000", os.time())
    end
    local rid = string.format("A-%s-T%d-%06d", phase_tag, tid, req_count)
    if log_file then
        log_file:write(rid .. "," .. epoch .. "," .. epoch .. ",192.168.10.10,serangan,terkirim,0\n")
    end
    return wrk.format("GET", "/", {["X-Req-ID"] = rid})
end

function done(summary, latency, requests)
    if log_file then log_file:close() end
end
