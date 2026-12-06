-- Read-only, for --benchmark runs (the save is never written). Writes once:
--   savefin.txt     victory flags, unlocked locations, item totals and platforms
--   ship_<name>.txt the two Aquilo ships as blueprint strings
--   savefin_aquilo.txt  what the Aquilo machines for the Victory Ship parts lack, their speed and their circuit signals
local function W(file, s) helpers.write_file(file, s .. "\n", true) end
local function inv_line(inv)
  if not inv then return "-" end
  local t = {} for _, it in pairs(inv.get_contents()) do t[#t + 1] = it.name .. "=" .. it.count end
  return #t > 0 and table.concat(t, " ") or "empty"
end
local function status_name(e) for k, v in pairs(defines.entity_status) do if v == e.status then return k end end return "?" end
local function sigs(e)
  local o = {}
  for _, w in pairs({defines.wire_connector_id.circuit_red, defines.wire_connector_id.circuit_green}) do
    local n = e.get_circuit_network(w)
    if n then
      local t = {} for _, s in pairs(n.signals or {}) do t[#t + 1] = s.signal.name .. "=" .. s.count end
      o[#o + 1] = (w == defines.wire_connector_id.circuit_red and "red" or "green") .. "[" .. table.concat(t, " ") .. "]"
    end
  end
  return table.concat(o, " ")
end
local done = false
script.on_event(defines.events.on_tick, function()
  if done then return end
  done = true
  local f = game.forces.player
  local OUT = "savefin.txt"
  W(OUT, "tick " .. game.tick .. " finished=" .. tostring(game.finished) .. " finished_but_continuing=" .. tostring(game.finished_but_continuing))
  if remote.interfaces["space_finish_script"] then W(OUT, "no_victory=" .. tostring(remote.call("space_finish_script", "get_no_victory"))) end
  for name, _ in pairs(prototypes.space_location) do W(OUT, "location " .. name .. " unlocked=" .. tostring(f.is_space_location_unlocked(name))) end
  for _, it in pairs({"promethium-asteroid-chunk", "promethium-science-pack", "cryogenic-science-pack", "quantum-processor", "railgun-ammo", "railgun-turret", "rocket-turret", "fusion-power-cell", "fusion-reactor", "fusion-generator"}) do
    local ti, to = 0, 0
    for _, s in pairs(game.surfaces) do local st = f.get_item_production_statistics(s); ti = ti + st.get_input_count(it); to = to + st.get_output_count(it) end
    W(OUT, "item " .. it .. " made=" .. ti .. " used=" .. to)
  end
  for _, p in pairs(f.platforms) do
    local c = {}
    for _, e in pairs(p.surface.find_entities_filtered{name = {"railgun-turret", "rocket-turret", "gun-turret", "thruster", "asteroid-collector"}}) do c[e.name] = (c[e.name] or 0) + 1 end
    local t = {} for k, v in pairs(c) do t[#t + 1] = k .. "=" .. v end
    W(OUT, "platform '" .. p.name .. "' loc=" .. tostring(p.space_location and p.space_location.name) .. " " .. table.concat(t, " "))
    if p.name == "Aquilo 2" or p.name == "aquilo" then
      local inv = game.create_inventory(1); local stack = inv[1]
      stack.set_stack{name = "blueprint"}
      stack.create_blueprint{surface = p.surface, force = f, area = {{-400, -400}, {400, 400}}, always_include_tiles = true, include_modules = true, include_station_names = true, include_fuel = true}
      helpers.write_file("ship_" .. p.name:gsub(" ", "_") .. ".txt", stack.export_stack())
      inv.destroy()
      local ga = 0
      for _, tu in pairs(p.surface.find_entities_filtered{name = "gun-turret"}) do ga = ga + tu.get_item_count("firearm-magazine") end
      W(OUT, "   hub " .. inv_line(p.hub.get_inventory(defines.inventory.hub_main)) .. " | magazines in gun turrets " .. ga)
    end
  end
  local A = "savefin_aquilo.txt"
  local want = {["quantum-processor"] = 1, ["railgun-turret"] = 1, ["fusion-reactor"] = 1, ["fusion-generator"] = 1, ["lithium"] = 1, ["lithium-plate"] = 1, ["fluoroketone"] = 1, ["fluoroketone-cooling"] = 1}
  for _, e in pairs(game.surfaces.aquilo.find_entities_filtered{type = {"assembling-machine", "furnace"}}) do
    local r = e.get_recipe()
    if r and want[r.name] then
      local cb = e.get_control_behavior()
      local cond = (cb and cb.circuit_enable_disable) and (" enable_if=" .. serpent.line(cb.circuit_condition)) or ""
      W(A, string.format("%s %s @%d,%d status=%s speed=%.3f in=[%s]%s %s", e.name, r.name, e.position.x, e.position.y, status_name(e), e.crafting_speed, inv_line(e.get_inventory(defines.inventory.crafter_input)), cond, sigs(e)))
    end
  end
  for _, n in pairs({"carbon-fiber", "superconductor", "holmium-plate", "lithium-plate", "tungsten-carbide", "tungsten-plate", "processing-unit"}) do
    local c = 0 for _, x in pairs(f.logistic_networks["aquilo"] or {}) do c = c + x.get_item_count(n) end
    W(A, "aquilo network " .. n .. "=" .. c)
  end
end)
