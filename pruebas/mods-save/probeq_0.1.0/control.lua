-- Read-only probe on a copy of the save (benchmark mode, never saved).
-- Writes the Nauvis stock by quality of every Victory Ship item, what Nauvis made by quality, and the machines that make them.
local OUT = "probeq.txt"
local function P(s) helpers.write_file(OUT, s .. "\n", true) end
local ITEMS = {"asteroid-collector", "speed-module-3", "efficiency-module-3", "productivity-module-3", "fusion-power-cell", "fluoroketone-cold-barrel",
  "thruster", "crusher", "gun-turret", "rocket-turret", "railgun-turret", "fusion-reactor", "fusion-generator", "cargo-bay", "foundry", "cryogenic-plant",
  "assembling-machine-3", "chemical-plant", "beacon", "bulk-inserter", "stack-inserter", "long-handed-inserter", "turbo-transport-belt",
  "turbo-underground-belt", "turbo-splitter", "pipe", "pipe-to-ground", "pump", "storage-tank", "radar", "small-lamp", "solar-panel",
  "decider-combinator", "arithmetic-combinator", "constant-combinator", "space-platform-foundation"}
local QS = {"normal", "uncommon", "rare", "epic", "legendary"}
local done = false
script.on_event(defines.events.on_tick, function()
  if done then return end
  done = true
  local f = game.forces.player
  for _, surf in pairs({"nauvis", "aquilo"}) do
    local stock = {}
    for _, n in pairs(f.logistic_networks[surf] or {}) do
      for _, c in pairs(n.get_contents()) do local k = c.name .. "/" .. (c.quality or "normal"); stock[k] = (stock[k] or 0) + c.count end
    end
    local fs = f.get_item_production_statistics(surf)
    P("== " .. surf .. ": logistic network stock | made ever (production statistics) by quality")
    for _, it in pairs(ITEMS) do
      local a, b = {}, {}
      for _, q in pairs(QS) do
        local s = stock[it .. "/" .. q] or 0
        local m = fs.get_input_count({name = it, quality = q})
        if s > 0 then a[#a + 1] = q .. "=" .. s end
        if m > 0 then b[#b + 1] = q .. "=" .. m end
      end
      P(string.format("  %-26s stock %-40s made %s", it, table.concat(a, " "), table.concat(b, " ")))
    end
  end
  local want = {}
  for _, it in pairs(ITEMS) do want[it] = true end
  for _, surf in pairs({"nauvis", "aquilo", "vulcanus", "fulgora", "gleba"}) do
    local s = game.surfaces[surf]
    if s then
      for _, e in pairs(s.find_entities_filtered{type = {"assembling-machine"}}) do
        local r, q = e.get_recipe()
        if r and want[r.name] then
          local mods = {}
          local mi = e.get_module_inventory()
          if mi then for _, c in pairs(mi.get_contents()) do mods[#mods + 1] = c.name .. "/" .. (c.quality or "normal") .. "x" .. c.count end end
          local cb = e.get_control_behavior()
          P(string.format("  maker %-8s %-26s recipe quality %-9s at %.1f,%.1f modules [%s] circuit_enable=%s status=%s", surf, r.name, q and q.name or "?", e.position.x, e.position.y,
            table.concat(mods, " "), tostring(cb and cb.circuit_enable_disable), tostring(e.status)))
        end
      end
    end
  end
  P("done")
end)
