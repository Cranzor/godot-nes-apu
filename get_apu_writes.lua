-- made for MesenCE emulator
-- go to Debug -> Scripts -> File -> Open, and open this file
-- before you run it, go to Script -> Settings, and enable "Allow access to I/O and OS functions" (for file write)
-- after, set file_path variable to your preferred path
-- then, press S to start and D to stop
-- once stopped, the file will contain lines in the following repeated format: XXXXYY
-- XXXX is the register being written to, and YY is the value being written (both in hex)
-- each line is a new frame

local file_path = "" -- fill in this file path
local started = false
local write_to_file = false
local can_press_start = true
local can_press_end = true
local final_string = ""


function string.starts(String,Start)
   return string.sub(String,1,string.len(Start))==Start
end


function get_starting_state() -- from DisplayState.lua built-in script
  local state = emu.getState()

  local keys={}
  local n=0
  for k,v in pairs(state) do
    n=n+1
    keys[n]=k
  end

  table.sort(keys)

  local output = ''
  for i = 1, #keys do
    if string.starts(keys[i], "apu") then
      output = output .. keys[i] ..': ' .. tostring(state[keys[i]]) .. '\r'
    end
  end

  final_string = output .. ","
end


function set_started_status() -- runs every frame
  if emu.isKeyPressed("S") and can_press_start then
    started = true
    can_press_start = false
    get_starting_state()
    emu.log("Logging all APU writes.")
  elseif emu.isKeyPressed("D") and can_press_end then
    started = false
    can_press_end = false
    write_to_file = true
    local output_string = "Wrote all APU writes to file: " .. file_path
    emu.log(output_string)
  end

  if not emu.isKeyPressed("S") then can_press_start = true end
  if not emu.isKeyPressed("D") then can_press_end = true end

  if started and final_string ~= "" then final_string = final_string .. "\n" end -- add a new line each frame

  if write_to_file then
    local out = assert(io.open(file_path, "w"))
    out:write(final_string)
    out:close()
    final_string = ""
    write_to_file = false
  end
end

function write_callback(address, value) -- runs every APU write
  local add_str = tostring(address)
  local add_str_formatted = string.format("%x", add_str)
  local val_str = tostring(value)
  local val_str_formatted = string.format("%x", val_str)
  if string.len(val_str_formatted) == 1 then val_str_formatted = "0" .. val_str_formatted end -- make single digit hex values have a leading zero

  if started then
    final_string = final_string .. add_str_formatted
    final_string = final_string .. val_str_formatted
  end
end

emu.addMemoryCallback(write_callback, emu.callbackType.write, 0x4000, 0x4017) -- APU registers are $4000-$4013, $4015, and $4017
emu.addEventCallback(set_started_status, emu.eventType.endFrame);