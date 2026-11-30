local bps = require("bp")
script.on_event(defines.events.on_tick, function(e)
  if e.tick ~= 5 then return end
  local out = {}
  local ok, err = pcall(function()
    local inv = game.create_inventory(1)
    for _, b in ipairs(bps) do
      local st = inv[1]; st.clear()
      local r = st.import_stack(b.s)
      local line = b.name .. " import=" .. r
      if st.valid_for_read then
        if st.is_blueprint_book then
          local binv = st.get_inventory(defines.inventory.item_main)
          line = line .. " BOOK label=" .. tostring(st.label)
          for i = 1, #binv do local s = binv[i]
            if s.valid_for_read and s.is_blueprint then line = line .. "\n   [" .. i .. "] " .. tostring(s.label) .. " entities=" .. s.get_blueprint_entity_count() .. " setup=" .. tostring(s.is_blueprint_setup()) end
          end
        elseif st.is_blueprint then line = line .. " BP " .. tostring(st.label) .. " entities=" .. st.get_blueprint_entity_count() .. " setup=" .. tostring(st.is_blueprint_setup()) end
      end
      out[#out + 1] = line
    end
  end)
  if not ok then out[#out + 1] = "ERROR " .. tostring(err) end
  helpers.write_file("t1.txt", table.concat(out, "\n") .. "\n")
  script.finish_test(ok)
end)
