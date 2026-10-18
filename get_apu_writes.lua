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

-- DMC related
local sample_address = 0
local sample_length = 0
local sample_data = {}
local registered_sample_addresses = {}
local grabbed_sample_addresses = {}
local current_sample_data = ""
local current_sample_data_len = 0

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
    if next(sample_data) ~= nil then -- if sample_data isn't empty
      final_string = final_string .. ",\n"
      for k in pairs(sample_data) do
        final_string = final_string .. sample_data[k] .. "\n"
      end
    end

    local out = assert(io.open(file_path, "w"))
    out:write(final_string)
    out:close()
    final_string = ""
    write_to_file = false
  end
end


local function has_value (tab, val)
    for index, value in ipairs(tab) do
        if value == val then
            return true
        end
    end

    return false
end


-- this grabs all of the data for a given DMC sample to write to the output file
-- had a lot of issues finding a solution that works well due to sample memory values changing depending on time of access
-- this assumes that when the final byte of the sample is read, the rest of the sample data has not changed
-- probably does not work in all instances, but that's a downside of the APU implementation being standalone
function on_sample_memory_read(address, value)
  local sample_address_str = tostring(sample_address)
  local sample_address_hex_str = string.format("%x", sample_address_str)

  current_sample_data = sample_address_hex_str
  table.insert(grabbed_sample_addresses, address)
  for i = 0, sample_length - 1 do
    local sample_byte = emu.read(sample_address + (i), emu.memType.nesDebug)
    local byte_as_str = tostring(sample_byte)
    local byte_as_hex_str = string.format("%x", byte_as_str)
    if string.len(byte_as_hex_str) == 1 then byte_as_hex_str = "0" .. byte_as_hex_str end -- make single digit hex values have a leading zero
    current_sample_data = current_sample_data .. byte_as_hex_str
    current_sample_data_len = current_sample_data_len + 1
  end

  if string.len(current_sample_data) > 4 and not has_value(sample_data, current_sample_data) then
    table.insert(sample_data, current_sample_data)
    emu.log("Got DMC sample data starting at " .. sample_address_hex_str .. ". Length: " .. tostring(current_sample_data_len) .. " bytes." )
    --for k in pairs(sample_data) do emu.log(sample_data[k]) end
    emu.log("-----")
  end
  sample_length = 0
  current_sample_data_len = 0
end


function handle_dmc_samples(address, value)
  if address == 0x4012 then sample_address = 0xC000 + (value * 64) end
  if address == 0x4013 then sample_length = (value * 16) + 1 end


  if sample_address > 0 and sample_length > 0 and started then
    if not has_value(registered_sample_addresses, sample_address) then
      emu.addMemoryCallback(on_sample_memory_read, emu.callbackType.read, sample_address + sample_length - 1)
      table.insert(registered_sample_addresses, sample_address)
    end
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

  handle_dmc_samples(address, value)

end

emu.addMemoryCallback(write_callback, emu.callbackType.write, 0x4000, 0x4017) -- APU registers are $4000-$4013, $4015, and $4017
emu.addEventCallback(set_started_status, emu.eventType.endFrame);