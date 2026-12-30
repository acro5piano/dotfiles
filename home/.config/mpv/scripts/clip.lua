-- Export the A-B loop range as a clip, like ~/bin/video-cutter.sh.
--
--   l  set A, then B (built-in ab-loop; plays the range in a loop as a preview)
--   c  export A..B (or A..current position if B is not set yet), then clear the loop
--
-- Output: <dir>/<file>-slice-<mmss>-<mmss>.mp4, stream-copied (no re-encode).
-- Change the directory with script-opts=clip-dir=/some/path

local mp = require("mp")
local options = require("mp.options")
local utils = require("mp.utils")

local opts = { dir = "~/var/futsal" }
options.read_options(opts, "clip")

local function stamp(t)
    local s = math.floor(t)
    local h, m = math.floor(s / 3600), math.floor(s % 3600 / 60)
    if h > 0 then
        return string.format("%d%02d%02d", h, m, s % 60)
    end
    return string.format("%02d%02d", m, s % 60)
end

local function export()
    local path = mp.get_property("path")
    local a = mp.get_property_number("ab-loop-a")
    local b = mp.get_property_number("ab-loop-b") or mp.get_property_number("time-pos")
    if not path or not a then
        mp.osd_message("Clip: press l to set the start first")
        return
    end
    if b <= a then
        mp.osd_message("Clip: end must be after start")
        return
    end

    local dir = mp.command_native({ "expand-path", opts.dir })
    local _, name = utils.split_path(path)
    local output = utils.join_path(dir, string.format("%s-slice-%s-%s.mp4", name, stamp(a), stamp(b)))

    mp.osd_message("Clip: exporting " .. output, 3)
    mp.command_native_async({
        name = "subprocess",
        capture_stderr = true,
        playback_only = false,
        args = {
            "ffmpeg", "-hide_banner", "-loglevel", "error",
            "-ss", string.format("%.3f", a),
            "-to", string.format("%.3f", b),
            "-i", path,
            "-y", "-c", "copy", "-movflags", "+faststart",
            output,
        },
    }, function(_, res)
        if res.status == 0 then
            mp.osd_message("Clip: saved " .. output, 4)
        else
            mp.msg.error(res.stderr or res.error_string)
            mp.osd_message("Clip: ffmpeg failed (see terminal)", 4)
        end
    end)

    mp.set_property("ab-loop-a", "no")
    mp.set_property("ab-loop-b", "no")
end

mp.add_key_binding("c", "export", export)
