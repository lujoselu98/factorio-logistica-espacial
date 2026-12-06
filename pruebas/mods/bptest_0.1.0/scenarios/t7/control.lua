-- Full system: four planets with landing blocks and silos, eight platforms.
-- Planet factories are replaced by provider chests that the script keeps full.
local bps = require("bp")
local out = {}
local function P(s) out[#out + 1] = s end
local tag = script.test_arg or "ilim"
local RATE = tonumber(tag:match("^(%d+)"))  -- science per minute per kind; nil = unlimited
local function is_sci(n) return n:find("science%-pack") ~= nil end
-- tag "u1".."u3": science per minute that the user's factory can make at full speed (save josanti2027v2), per build step
local UCAP = {
  {electromagnetic = 82, agricultural = 410, metallurgic = 353, basic = 500},
  {electromagnetic = 600, agricultural = 410, metallurgic = 353, basic = 500},
  {electromagnetic = 600, agricultural = 410, metallurgic = 353, basic = 600},
  {electromagnetic = 600, agricultural = 600, metallurgic = 353, basic = 600},
  {electromagnetic = 600, agricultural = 600, metallurgic = 600, basic = 600},
  {electromagnetic = 82, agricultural = 410, metallurgic = 353, basic = 600},
  {electromagnetic = 82, agricultural = 600, metallurgic = 600, basic = 600},
  -- u8 to u13: steps from the save of 6 December 2026. u8 is what reached Nauvis per minute in a 3-hour run of that
  -- save with the science drained at Nauvis (lectura-save/save-2026-12-06/resumen-drenaje.txt).
  {electromagnetic = 240, agricultural = 437, metallurgic = 132, automation = 430, logistic = 363, military = 425, chemical = 233, production = 326, utility = 486},
  {electromagnetic = 240, agricultural = 437, metallurgic = 132, automation = 430, logistic = 363, military = 425, chemical = 600, production = 326, utility = 486},
  {electromagnetic = 240, agricultural = 437, metallurgic = 132, basic = 600},
  {electromagnetic = 240, agricultural = 437, metallurgic = 600, basic = 600},
  {electromagnetic = 600, agricultural = 437, metallurgic = 600, basic = 600},
  {electromagnetic = 600, agricultural = 600, metallurgic = 600, basic = 600},
  -- u14, u15: one more fix on top of u10, to compare with u11 (metallurgic) and with ss3 on u10
  {electromagnetic = 600, agricultural = 437, metallurgic = 132, basic = 600},
  {electromagnetic = 240, agricultural = 600, metallurgic = 132, basic = 600},
  -- u16: final state with Fulgora as on 6 December (electromagnetic 240), everything else at the run's limit
  {electromagnetic = 240, agricultural = 1000, metallurgic = 1000, basic = 1000},
  -- u17: basics, metallurgic and agricultural at 600, Fulgora as on 6 December
  {electromagnetic = 240, agricultural = 600, metallurgic = 600, basic = 600},
}
local UC = UCAP[tonumber(tag:match("u(%d+)")) or 0]
local BASICS = {automation = true, logistic = true, military = true, chemical = true, production = true, utility = true}
local function RT(it)
  if UC then
    local k = it:gsub("%-science%-pack", "")
    if UC[k] then return UC[k] end
    if BASICS[k] then return UC.basic end
  end
  return RATE
end
local function flush() helpers.write_file("t7_" .. tag .. ".txt", table.concat(out, "\n") .. "\n") end
local SN = {}; for k, v in pairs(defines.space_platform_state) do SN[v] = k end

local PLANETS = {"nauvis", "vulcanus", "gleba", "fulgora"}
local BLOCKS = {
  nauvis = {{"ours_nauvis", 0, 0}, {"silo_nauvis10", 56, 0}},
  vulcanus = {{"ours_vulcanus", 0, 0}, {"silo16", 56, 0}, {"silo_sci4", 0, 50}, {"silo_sci4", 50, 50}, {"silo_sci4", 0, 100}, {"silo_sci4", 50, 100}, {"silo_sci4", 0, 150}, {"silo_sci4", 50, 150}, {"silo_sci4", 0, 200}},
  gleba = {{"ours_gleba", 0, 0}, {"silo_agri4", 56, 0}},
  fulgora = {{"ours_fulgora", 0, 0}},
}
local SHIPS = {
  {"nave_ciencia_gleba_fulgora", "nauvis"}, {"nave_ciencia_vulcanus", "nauvis"}, {"acopio_ciencia_vulcanus", "nauvis"},
  {"exportadora_nauvis", "nauvis"}, {"exportadora_vulcanus", "nauvis"}, {"exportadora_gleba", "nauvis"}, {"exportadora_fulgora", "nauvis"},
  {"ss2", "nauvis"},
}
local WARMUP_MAX = 216000
if tag:find("split") then
  -- one science ship per planet and four space science platforms
  SHIPS[#SHIPS + 1] = {"nave_ciencia_gleba_fulgora", "nauvis", "nave_ciencia_fulgora"}
end
for i = 2, tonumber(tag:match("ss(%d)")) or 1 do SHIPS[#SHIPS + 1] = {"ss2", "nauvis", "ss2_" .. i} end
local st = {surf = {}, pfs = {}, chests = {}, launches = {}, drained = {}, silos = {}, pads = {}, feeds = {}, deaths = {}, lost = {}, made = {}, short = {}, fresh = {n = 0, sum = 0}, minammo = {}}
local BELT_SCI = {vulcanus = {}, gleba = {{"silo_agri4", 56, 0, 26, 28}}}
BELT_SCI.vulcanus[1] = {"silo_sci4", 25, 140, 60, 110}
local YMAX = {vulcanus = 262, nauvis = 135}
local D = defines.direction

local function import(key)
  local inv = game.create_inventory(1); local stack = inv[1]
  local r = stack.import_stack(bps[key]); if r ~= 0 then P("import " .. key .. " = " .. r) end
  return stack, inv
end
local function revive_all(s)
  for _, g in pairs(s.find_entities_filtered{type = "tile-ghost"}) do if g.valid then g.revive() end end
  for _, g in pairs(s.find_entities_filtered{type = "entity-ghost"}) do if g.valid then g.revive() end end
end
local function fulfil(s)
  local n = 0
  for _, pr in pairs(s.find_entities_filtered{type = "item-request-proxy"}) do
    local tg = pr.proxy_target
    for _, plan in pairs(pr.insert_plan or {}) do
      for _, pos in pairs(plan.items.in_inventory or {}) do
        local inv = tg and tg.get_inventory(pos.inventory)
        if inv then inv[pos.stack + 1].set_stack{name = plan.id.name, quality = plan.id.quality or "normal", count = pos.count or 1}; n = n + 1 end
      end
    end
    if pr.valid then pr.destroy() end
  end
  return n
end
local function setup_planet(name)
  local s = (name == "nauvis") and game.surfaces[1] or game.planets[name].create_surface()
  st.surf[name] = s
  local ymax = YMAX[name] or 120
  s.request_to_generate_chunks({25, ymax / 2 - 30}, 8); s.force_generate_chunk_requests()
  for _, x in pairs(s.find_entities({{-70, -60}, {120, ymax}})) do if x.valid and x.type ~= "character" then x.destroy() end end
  for _, x in pairs(s.find_entities_filtered{force = "enemy"}) do if x.valid then x.destroy() end end
  local tiles = {}
  for x = (name == "nauvis" and (tonumber(tag:match("bio(%d)")) or 0) > 3) and -130 or -70, 120 do for y = -60, ymax do tiles[#tiles + 1] = {name = "refined-concrete", position = {x, y}} end end
  s.set_tiles(tiles)
  s.create_global_electric_network()
  s.create_entity{name = "electric-energy-interface", position = {115, 100}, force = "player"}
  for _, b in pairs(BLOCKS[name]) do
    local stack, inv = import(b[1])
    stack.build_blueprint{surface = s, force = "player", position = {b[2], b[3]}, build_mode = defines.build_mode.forced}
    inv.destroy()
  end
end
local function add_roboports(name)
  local s = st.surf[name]; local n = 0
  local pos = {}
  for v = -20, 100, 20 do pos[#pos + 1] = {28, v}; pos[#pos + 1] = {84, v}; pos[#pos + 1] = {-34, v}; pos[#pos + 1] = {v, 28}; pos[#pos + 1] = {v, 84}; pos[#pos + 1] = {v, -34} end
  for _, p in pairs(pos) do
    if s.can_place_entity{name = "roboport", position = p, force = "player"} then
      local r = s.create_entity{name = "roboport", position = p, force = "player"}
      if r then r.insert{name = "logistic-robot", count = 50}; n = n + 1 end
    end
  end
  for _, pad in pairs(s.find_entities_filtered{name = "cargo-landing-pad"}) do st.pads[name] = pad end
  local near = s.find_entities_filtered{name = "roboport", position = st.pads[name].position, radius = 30}
  if near[1] then near[1].insert{name = "logistic-robot", count = 300} end
  return n
end
local function unpaired(s, b, kind)
  local r = {}
  for _, u in pairs(s.find_entities_filtered{type = "underground-belt", area = {{b[2] - b[4], b[3] - b[5]}, {b[2] + b[4], b[3] + b[5]}}}) do
    if u.belt_to_ground_type == kind and not u.underground_belt_neighbour then r[#r + 1] = u end
  end
  return r
end
local function mk(s, name, x, y, dir, typ)
  local e = s.create_entity{name = name, position = {x, y}, direction = dir, force = "player", type = typ}
  if not e then P("   could not place " .. name .. " @" .. x .. "," .. y) end
  return e
end
local function add_feed(name, items)
  local blocks = BELT_SCI[name]; if not blocks then return "no belt block" end
  local s = st.surf[name]
  local list = {}; for it in pairs(items) do if is_sci(it) then list[#list + 1] = it end end
  table.sort(list)
  local msg = ""
  for bi, b in pairs(blocks) do
    local ins, outs = unpaired(s, b, "input"), unpaired(s, b, "output")
    msg = msg .. " [block " .. bi .. " in=" .. #ins .. " out=" .. #outs
    local k = 0
    for _, N in pairs((#ins > 0) and {outs[1]} or outs) do
      k = k + 1
      local nx, ny = N.position.x, N.position.y
      local belt; local row = {}
      if ins[1] then
        -- closed loop: what the silos do not take goes round again
        local E = ins[1]; local ex, ey = E.position.x, E.position.y
        local yr = math.max(ny, ey) + 3
        mk(s, "turbo-underground-belt", ex, yr - 1, D.south, "output")
        mk(s, "turbo-transport-belt", ex, yr, D.west)
        for x = ex - 1, nx + 1, -1 do local e = mk(s, "turbo-transport-belt", x, yr, D.west); row[#row + 1] = e; if x == nx + 1 then belt = e end end
        mk(s, "turbo-transport-belt", nx, yr, D.north)
        mk(s, "turbo-underground-belt", nx, yr - 1, D.north, "input")
        msg = msg .. " loop"
      else
        mk(s, "turbo-underground-belt", nx, ny + 2, D.north, "input")
        belt = mk(s, "turbo-transport-belt", nx, ny + 3, D.north)
        msg = msg .. " feed"
      end
      local mine = (#outs > 1) and {list[k]} or list
      local acc = {}; for _, it in pairs(mine) do acc[it] = 0 end
      st.feeds[#st.feeds + 1] = {planet = name, belt = belt, items = mine, acc = acc, idx = 0, row = row}
      msg = msg .. " " .. table.concat(mine, ",") .. " @" .. nx .. "," .. ny
    end
    msg = msg .. "]"
  end
  return msg
end
local function count(tbl, k, n) tbl[k] = (tbl[k] or 0) + n end
-- Real labs and real infinite research on Nauvis (tag "tech")
local build_techs
local NLABS, ROTATE = 100, 72000
local TECH = tag:find("tech") ~= nil
local BIO = tag:find("bio") ~= nil
local NBIO = tonumber(tag:match("bio(%d)")) or 1
if BIO then local cells = {{0, 50}, {50, 50}, {0, 100}, {-60, 50}, {-60, 100}}; for i = 1, NBIO do BLOCKS.nauvis[#BLOCKS.nauvis + 1] = {"biolab", cells[i][1], cells[i][2]} end end
local SCI10 = {"automation", "logistic", "military", "chemical", "production", "utility", "space", "metallurgic", "agricultural", "electromagnetic"}
local function setup_bio()
  build_techs()
  local s = st.surf.nauvis
  st.labs = s.find_entities_filtered{name = "biolab"}
  local n = 0
  -- with more than 3 blocks: a sparser grid over the whole lab area, no cap, so every block is covered
  local x0, step, cap = -30, 6, 14 * NBIO
  if NBIO > 3 then x0, step, cap = -95, 10, 1e9 end
  for x = x0, 80, step do for y = 20, 130, step do
    if n < cap and s.can_place_entity{name = "roboport", position = {x, y}, force = "player"} then
      local r = s.create_entity{name = "roboport", position = {x, y}, force = "player"}
      r.insert{name = "logistic-robot", count = 50}; r.destructible = false; n = n + 1
    end
  end end
  local m = {}
  for _, it in pairs(st.labs[1].get_module_inventory().get_contents()) do m[#m + 1] = it.name .. "=" .. it.count end
  local bm = {}
  for _, b in pairs(s.find_entities_filtered{name = "beacon"}) do for _, it in pairs(b.get_module_inventory().get_contents()) do bm[it.name .. "/" .. it.quality] = (bm[it.name .. "/" .. it.quality] or 0) + it.count end end
  for k, v in pairs(bm) do P("beacon modules on Nauvis: " .. k .. " x" .. v) end
  P("biolabs " .. #st.labs .. " | modules in first: " .. table.concat(m, " ") .. " | beacons " .. #s.find_entities_filtered{name = "beacon"} .. " | extra roboports " .. n .. " | radars " .. #s.find_entities_filtered{name = "radar"})
end
local function run_bio(t)
  local f = game.forces.player
  local ES = defines.entity_status
  local w = 0; for _, lab in pairs(st.labs) do if lab.status == ES.working then w = w + 1 end end
  if not st.esn then st.esn = {}; for k, v in pairs(ES) do st.esn[v] = k end end
  st.labst = st.labst or {}; st.padempty = st.padempty or {}
  for _, lab in pairs(st.labs) do if lab.status ~= ES.working then count(st.labst, st.esn[lab.status] or "?", 1) end end
  local idx = math.floor(math.max(0, t - 144000) / ROTATE) % #st.techs + 1
  local tc = st.techs[idx]
  if st.cur ~= idx then st.cur = idx; P(string.format("TECH minute %.0f -> %s", t / 3600, tc.name)) end
  if t % 36000 == 0 then
    -- which logistic network feeds each Biolab Block, and how busy the robots are
    local s = st.surf.nauvis
    local padnet = s.find_logistic_network_by_position(st.pads.nauvis.position, "player")
    local rows = {}
    for _, lab in pairs(st.labs) do
      local net = s.find_logistic_network_by_position(lab.position, "player")
      local band = math.floor(lab.position.y / 50) * 50 .. "/" .. math.floor(lab.position.x / 50) * 50
      local r = rows[band] or {n = 0, same = 0, work = 0}
      r.n = r.n + 1; if net and padnet and net.network_id == padnet.network_id then r.same = r.same + 1 end
      if lab.status == ES.working then r.work = r.work + 1 end
      rows[band] = r
    end
    local o = {}; for k, r in pairs(rows) do o[#o + 1] = string.format("%s: %d labs, %d in the pad network, %d working", k, r.n, r.same, r.work) end
    P(string.format("LABNET minute %.0f | pad network robots %s available of %s | %s", t / 3600, padnet and padnet.available_logistic_robots or "?", padnet and padnet.all_logistic_robots or "?", table.concat(o, " ; ")))
  end
  if t > 144000 then
    local pinv = st.pads.nauvis.get_inventory(defines.inventory.cargo_landing_pad_main)
    for _, nm in pairs(tc.ing) do if not (nm:find("cryogenic") or nm:find("promethium")) and pinv.get_item_count(nm) == 0 then count(st.padempty, nm, 1) end end
  end
  local cr0 = f.current_research
  if not cr0 or cr0.name ~= tc.name then f.research_queue = {tc.name} end
  local cr = f.current_research; local nm = cr and cr.name or "(none)"
  st.techuse = st.techuse or {}; st.techuse[nm] = st.techuse[nm] or {w = 0, n = 0}
  st.techuse[nm].w = st.techuse[nm].w + w; st.techuse[nm].n = st.techuse[nm].n + #st.labs
  st.labwork = (st.labwork or 0) + w; st.labticks = (st.labticks or 0) + #st.labs
  if t % 3600 == 0 then
    local stats = f.get_item_production_statistics(st.surf.nauvis)
    for _, k in pairs(SCI10) do st.drained[k .. "-science-pack"] = stats.get_output_count(k .. "-science-pack") end
    local ok, v = pcall(function() return st.labs[1].speed_bonus end); st.labspeed = ok and v or "?"
  end
end
local function setup_labs()
  local s = st.surf.nauvis; st.labs = {}
  for x = -68, -40, 4 do for y = -56, 116, 4 do
    if #st.labs < NLABS and s.can_place_entity{name = "lab", position = {x, y}, force = "player"} then
      st.labs[#st.labs + 1] = s.create_entity{name = "lab", position = {x, y}, force = "player"}
    end
  end end
  build_techs()
end
build_techs = function()
  st.techs = {}
  for name, tch in pairs(game.forces.player.technologies) do
    if tch.enabled and not tch.researched and tch.prototype.max_level > tch.level then
      local ing, ok = {}, true
      for _, i in pairs(tch.research_unit_ingredients) do
        ing[#ing + 1] = i.name
        if i.name:find("cryogenic") or i.name:find("promethium") then ok = false end
      end
      if tag:find("rp") then ok = (name == "research-productivity") end
      if ok then st.techs[#st.techs + 1] = {name = name, ing = ing, energy = tch.research_unit_energy} end
    end
  end
  table.sort(st.techs, function(a, b) return a.name < b.name end)
  P("infinite technologies without Aquilo science: " .. #st.techs)
  for i, x in pairs(st.techs) do
    local short = {}; for _, n in pairs(x.ing) do short[#short + 1] = (n:gsub("%-science%-pack", "")) end
    P(string.format("   %2d %-40s %3.0f s/unit  %s", i, x.name, x.energy / 60, table.concat(short, " ")))
  end
end
local function run_labs(t)
  local f = game.forces.player
  local idx = math.floor(math.max(0, t - 144000) / ROTATE) % #st.techs + 1  -- rotation starts at minute 40, after the ships warm up
  local tc = st.techs[idx]
  if st.cur ~= idx then
    st.cur = idx
    P(string.format("TECH minute %.0f -> %s", t / 3600, tc.name))
  end
  local cr = f.current_research
  if not cr or cr.name ~= tc.name then f.research_queue = {tc.name} end
  -- lab speed so that all labs together use RATE units per minute at most
  f.laboratory_speed_modifier = math.max(0, (RATE or 1000) / 60 * (tc.energy / 60) / #st.labs - 1)
  local inv = st.pads.nauvis.get_inventory(defines.inventory.cargo_landing_pad_main)
  for _, nm in pairs(tc.ing) do
    -- Aquilo sciences (and space science with tag "sp") are given to the labs directly, as if their supply had no limit
    local free = nm:find("cryogenic") or nm:find("promethium") or (tag:find("freespace") and nm:find("space%-science"))
    for _, lab in pairs(st.labs) do
      local li = lab.get_inventory(defines.inventory.lab_input)
      local need = 12 - li.get_item_count(nm)
      if need > 0 and free then
        li.insert{name = nm, count = need}
      elseif need > 0 then
        local stack = inv.find_item_stack(nm)
        if not stack then break end
        local k = math.min(need, stack.count)
        local sp = stack.spoil_percent
        local got = li.insert{name = nm, count = k, spoil_percent = sp}
        if got > 0 then
          stack.count = stack.count - got
          count(st.drained, nm, got)
          if nm == "agricultural-science-pack" then st.fresh.n = st.fresh.n + got; st.fresh.sum = st.fresh.sum + got * sp end
        end
      end
    end
  end
  local ES = defines.entity_status
  local w = 0; for _, lab in pairs(st.labs) do if lab.status == ES.working then w = w + 1 end end
  st.labwork = (st.labwork or 0) + w; st.labticks = (st.labticks or 0) + #st.labs
  st.techuse = st.techuse or {}; st.techuse[tc.name] = st.techuse[tc.name] or {w = 0, n = 0}
  st.techuse[tc.name].w = st.techuse[tc.name].w + w; st.techuse[tc.name].n = st.techuse[tc.name].n + #st.labs
end
local function add_supply(name, items)
  local s = st.surf[name]; local i = 0; local list = {}
  for item in pairs(items) do
   if not (BELT_SCI[name] and is_sci(item)) then
    local p = s.find_non_colliding_position("passive-provider-chest", {-30, -24 + i}, 12, 1)
    if p then
      local c = s.create_entity{name = "passive-provider-chest", position = p, force = "player"}
      list[#list + 1] = {chest = c, item = item, target = math.min(prototypes.item[item].stack_size * 48, 4000)}
    else P("no room for supply chest of " .. item .. " on " .. name) end
    i = i + 1
   end
  end
  st.chests[name] = list
  return #list
end
local function fill_tanks(pf)
  local s = pf.surface
  local nthr = #s.find_entities_filtered{name = "thruster"}
  if nthr == 0 then return end
  for _, t in pairs(s.find_entities_filtered{name = "storage-tank"}) do
    local nm = next(t.get_fluid_contents())
    if not nm then nm = (t.position.y > 10) and ((t.position.x < 0) and "thruster-fuel" or "thruster-oxidizer") or "water" end
    if nthr == 7 and t.position.y < 25 then nm = "water" end
    t.insert_fluid{name = nm, amount = 25000}
  end
end
local function pf_status(e)
  local pf = e.pf; if not pf.valid then return "  " .. e.key .. " DESTROYED" end
  local hub = pf.hub
  local loc = pf.space_location and pf.space_location.name or (pf.space_connection and ("ruta " .. pf.space_connection.name) or "?")
  local n = 0; for _, it in pairs(hub.get_inventory(defines.inventory.hub_main).get_contents()) do n = n + it.count end
  return string.format("  %-28s %-22s %-18s items=%-6d ammo=%d (min %d)", e.key, loc, tostring(SN[pf.state]), n, hub.get_item_count("firearm-magazine"), st.minammo[e.key] or -1)
end

script.on_event(defines.events.on_rocket_launched, function(e)
  local silo = e.rocket_silo
  local n = silo and silo.valid and silo.surface.name or "?"
  st.launches[n] = (st.launches[n] or 0) + 1
end)

script.on_event(defines.events.on_entity_died, function(e)
  local ent = e.entity
  if ent.force.name ~= "player" then return end
  local k = ent.surface.name
  for _, p in pairs(st.pfs) do if p.pf.valid and p.pf.surface == ent.surface then k = p.key end end
  st.deaths[k] = st.deaths[k] or {}
  count(st.deaths[k], ent.name, 1)
end)

script.on_event(defines.events.on_tick, function(e)
  local ok, err = pcall(function()
    local t = e.tick
    if t == 2 then
      P("== t7 " .. tag)
      local f = game.forces.player
      f.research_all_technologies()
      P("   research: speed +" .. f.laboratory_speed_modifier .. " | lab productivity " .. f.laboratory_productivity_bonus .. " | rocket-part productivity " .. f.recipes["rocket-part"].productivity_bonus)
      if tag:find("real") then
        -- the user's game: no research productivity and no rocket part productivity (Aquilo techs)
        f.laboratory_productivity_bonus = 0
        f.recipes["rocket-part"].productivity_bonus = 0
        P("   real: lab productivity " .. f.laboratory_productivity_bonus .. " | rocket-part productivity " .. f.recipes["rocket-part"].productivity_bonus)
      end
      game.map_settings.enemy_expansion.enabled = false
      game.map_settings.pollution.enabled = false
      for _, pl in pairs(game.players) do if pl.character then pl.teleport({110, 110}) end end
      for _, n in pairs(PLANETS) do setup_planet(n) end
      for _, sh in pairs(SHIPS) do
        local pf = f.create_space_platform{name = sh[3] or sh[1], planet = sh[2], starter_pack = "space-platform-starter-pack"}
        pf.apply_starter_pack()
        st.pfs[#st.pfs + 1] = {key = sh[3] or sh[1], bp = sh[1], pf = pf}
      end
    elseif t == 10 then
      for _, e2 in pairs(st.pfs) do
        local stack, inv = import(e2.bp)
        stack.build_blueprint{surface = e2.pf.surface, force = "player", position = {0, 0}, build_mode = defines.build_mode.forced}
        inv.destroy()
      end
    elseif t > 10 and t < 119 then
      for _, e2 in pairs(st.pfs) do revive_all(e2.pf.surface) end
      if t < 16 then for _, s in pairs(st.surf) do revive_all(s) end end
    elseif t == 119 then
      for n, s in pairs(st.surf) do
        local g = #s.find_entities_filtered{type = "entity-ghost"}
        P(n .. ": modules " .. fulfil(s) .. " ghosts left " .. g .. " roboports added " .. add_roboports(n) .. " silos " .. #s.find_entities_filtered{name = "rocket-silo"})
        if g > 0 then for _, x in pairs(s.find_entities_filtered{type = "entity-ghost"}) do P("   ghost " .. x.ghost_name .. " @" .. x.position.x .. "," .. x.position.y) end end
      end
      for _, e2 in pairs(st.pfs) do
        local s = e2.pf.surface
        P(e2.key .. ": modules " .. fulfil(s) .. " ghosts left " .. #s.find_entities_filtered{type = "entity-ghost"} .. " tiles " .. s.count_tiles_filtered{name = "space-platform-foundation"})
      end
    elseif t == 120 then
      local supply = {}; for _, n in pairs(PLANETS) do supply[n] = {} end
      for _, e2 in pairs(st.pfs) do
        local pf = e2.pf
        for _, sec in pairs(pf.hub.get_logistic_sections().sections) do
          if not sec.active then sec.active = true end
          for _, x in pairs(sec.filters) do
            if x.value and x.import_from and supply[x.import_from.name] and (x.min or 0) > 0 then supply[x.import_from.name][x.value.name] = true end
          end
        end
      end
      if BIO and tag:find("rp") then supply.nauvis["cryogenic-science-pack"] = true; supply.nauvis["promethium-science-pack"] = true end
      for n, s in pairs(st.surf) do
        P(n .. ": supply chests " .. add_supply(n, supply[n]) .. " | " .. add_feed(n, supply[n]))
        st.silos[n] = s.find_entities_filtered{name = "rocket-silo"}
        for _, x in pairs(s.find_entities_filtered{force = "player"}) do x.destructible = false end
      end
      for _, x in pairs({{"science ship", st.pfs[1].pf.hub.get_logistic_sections().sections}, {"Nauvis pad", st.pads.nauvis.get_logistic_sections().sections}}) do
        for _, sec in pairs(x[2]) do for _, fl in pairs(sec.filters) do if fl.value and fl.value.name == "agricultural-science-pack" then P("BLUEPRINT agricultural request on " .. x[1] .. " [" .. tostring(sec.group) .. "] = " .. tostring(fl.min)) end end end
      end
      if TECH then setup_labs() end
      if BIO then setup_bio() end
      local function raise(sections, where, all)
        local N = all or 4000
        for _, sec in pairs(sections) do
          for i, x in pairs(sec.filters) do
            if x.value and (x.value.name == "agricultural-science-pack" or (all and is_sci(x.value.name))) then
              local old = x.min; x.min = N; if x.max and x.max < N then x.max = nil end
              sec.set_slot(i, x)
              P(x.value.name .. " request " .. where .. " [" .. tostring(sec.group) .. "]: " .. tostring(old) .. " -> " .. tostring(sec.filters[i].min))
            end
          end
        end
      end
      if tag:find("split") then
        for _, e2 in pairs(st.pfs) do
          if e2.bp == "nave_ciencia_gleba_fulgora" then
            local drop = (e2.key == "nave_ciencia_fulgora") and "agricultural-science-pack" or "electromagnetic-science-pack"
            local keep = (e2.key == "nave_ciencia_fulgora") and "fulgora" or "gleba"
            for _, sec in pairs(e2.pf.hub.get_logistic_sections().sections) do
              local has = false
              for _, x in pairs(sec.filters) do if x.value and x.value.name == drop then has = true end end
              if has then
                sec.group = ""
                for i, x in pairs(sec.filters) do if x.value and x.value.name == drop then sec.clear_slot(i) end end
              end
            end
            local sch = e2.pf.get_schedule(); local its = {}
            for _, it in pairs(sch.get_interrupts()) do
              local st0 = it.targets and it.targets[1] and it.targets[1].station
              if st0 == keep then its[#its + 1] = it end
            end
            sch.set_interrupts(its)
            local fl = {}
            for _, sec in pairs(e2.pf.hub.get_logistic_sections().sections) do for _, x in pairs(sec.filters) do if x.value and is_sci(x.value.name) then fl[#fl + 1] = x.value.name .. "=" .. tostring(x.min) end end end
            P("SPLIT " .. e2.key .. ": interrupts kept " .. #its .. " | science requests " .. table.concat(fl, " "))
          end
        end
      end
      if tag:find("a4") and tag:find("split") then for _, e2 in pairs(st.pfs) do if e2.bp == "nave_ciencia_gleba_fulgora" then raise(e2.pf.hub.get_logistic_sections().sections, "on " .. e2.key) end end end
      if tag:find("a4") and not tag:find("split") then raise(st.pfs[1].pf.hub.get_logistic_sections().sections, "on the science ship") end
      -- tag "b8": every science request on the Nauvis pad and on the Vulcanus science ship goes to 8000
      if tag:find("b8") then
        raise(st.pads.nauvis.get_logistic_sections().sections, "on the Nauvis pad", 8000)
        for _, c in pairs(st.surf.nauvis.find_entities_filtered{name = "constant-combinator"}) do raise(c.get_control_behavior().sections, "on the Nauvis pad", 8000) end
        for _, e2 in pairs(st.pfs) do if e2.bp == "nave_ciencia_vulcanus" then raise(e2.pf.hub.get_logistic_sections().sections, "on " .. e2.key, 8000) end end
      end
      if tag:find("p4") then
        raise(st.pads.nauvis.get_logistic_sections().sections, "on the Nauvis pad")
        for _, c in pairs(st.surf.nauvis.find_entities_filtered{name = "constant-combinator"}) do raise(c.get_control_behavior().sections, "on the Nauvis pad") end
      end
      flush()
    elseif t > 120 then
      if t % 60 == 0 then
        for n, list in pairs(st.silos) do
          for _, silo in pairs(list) do
            local inv = silo.get_inventory(defines.inventory.crafter_input)
            for _, it in pairs({"processing-unit", "low-density-structure", "rocket-fuel"}) do
              local c = inv.get_item_count(it); if c < 50 then inv.insert{name = it, count = 50 - c} end
            end
          end
        end
      end
      if tag:find("diag") and t % 3600 == 0 then
        for _, e2 in pairs(st.pfs) do
          if e2.pf.valid and (e2.key == "acopio_ciencia_vulcanus" or e2.key == "exportadora_gleba" or e2.key == "exportadora_nauvis") then
            local s = e2.pf.surface; local tur = s.find_entities_filtered{name = "gun-turret"}
            local with, tot = 0, 0
            for _, x in pairs(tur) do local c = x.get_item_count("firearm-magazine"); tot = tot + c; if c > 0 then with = with + 1 end end
            local onbelt = 0
            for _, b in pairs(s.find_entities_filtered{type = "transport-belt"}) do onbelt = onbelt + b.get_item_count("firearm-magazine") end
            local dd = 0; for _, v in pairs(st.deaths[e2.key] or {}) do dd = dd + v end
            local ast = #s.find_entities_filtered{type = "asteroid"}
            local am = s.find_entities_filtered{name = "assembling-machine-3"}[1]
            local ES = {}; for k, v in pairs(defines.entity_status) do ES[v] = k end
            local hub = e2.pf.hub
            P("   assembler " .. (am and ES[am.status] or "none") .. " made=" .. (am and am.products_finished or -1) .. " hub: iron-plate=" .. hub.get_item_count("iron-plate") .. " iron-ore=" .. hub.get_item_count("iron-ore") .. " chunks m/c/o=" .. hub.get_item_count("metallic-asteroid-chunk") .. "/" .. hub.get_item_count("carbonic-asteroid-chunk") .. "/" .. hub.get_item_count("oxide-asteroid-chunk") .. " green=" .. (hub.get_signal({type = "virtual", name = "signal-green"}, defines.wire_connector_id.circuit_red) or 0) .. " calcite=" .. hub.get_item_count("calcite") .. " ice=" .. hub.get_item_count("ice"))
            P(string.format("DIAG t=%d %s loc=%s hub_ammo=%d turrets=%d with_ammo=%d ammo_in_turrets=%d ammo_on_belts=%d deaths=%d asteroids=%d speed=%.0f", t, e2.key, e2.pf.space_location and e2.pf.space_location.name or "ruta", e2.pf.hub.get_item_count("firearm-magazine"), #tur, with, tot, onbelt, dd, ast, (e2.pf.speed or 0) * 60))
          end
        end
      end
      if tag:find("gf") then
        local e2 = st.pfs[1]; local pf = e2.pf
        if t % 20 == 0 then
          for _, e3 in pairs(st.pfs) do
            if e3.bp == "nave_ciencia_gleba_fulgora" and e3.pf.valid and e3.pf.space_location and e3.pf.space_location.name ~= e3.loc then
              e3.loc = e3.pf.space_location.name; st.visits = st.visits or {}
              count(st.visits, (e3.key == "nave_ciencia_fulgora" and "F_" or "") .. e3.loc, 1)
            end
          end
        end
        if false then
          local sch = pf.get_schedule()
          local recs = {}
          for i = 1, sch.get_record_count() do local r = sch.get_record({schedule_index = i}); recs[#recs + 1] = (r.station or "?") .. (r.temporary and "*" or "") end
          local sig = tostring(SN[pf.state]) .. "|" .. tostring(pf.space_location and pf.space_location.name) .. "|" .. tostring(sch.current) .. "|" .. table.concat(recs, ",")
          if sig ~= st.gfsig then
            st.gfsig = sig
            local hub = pf.hub
            P(string.format("GF min %.1f %s agri=%d em=%d spoilage=%d fuel_green=%d", t / 3600, sig, hub.get_item_count("agricultural-science-pack"), hub.get_item_count("electromagnetic-science-pack"), hub.get_item_count("spoilage"), hub.get_signal({type = "virtual", name = "signal-green"}, defines.wire_connector_id.circuit_red) or 0))
          end
        end
        if t % 36000 == 0 and tag:find("snap") then
          local function inv_s(inv) local r = {}; for _, it in pairs(inv.get_contents()) do r[#r + 1] = it.name .. "=" .. it.count end; return table.concat(r, " ") end
          local s = st.surf.gleba; local b = BELT_SCI.gleba[1]
          local area = {{b[2] - 26, b[3] - 26}, {b[2] + 26, b[3] + 30}}
          P(string.format("GLEBA min %d", t / 3600))
          for _, x in pairs(s.find_entities_filtered{name = "rocket-silo", area = area}) do
            local ES = {}; for k, v in pairs(defines.entity_status) do ES[v] = k end
            P("   silo @" .. x.position.x .. "," .. x.position.y .. " status=" .. tostring(ES[x.status]) .. " parts=" .. x.rocket_parts .. " cargo: " .. inv_s(x.get_inventory(defines.inventory.rocket_silo_rocket)) .. " auto=" .. tostring(x.use_transitional_requests))
          end
          for _, x in pairs(s.find_entities_filtered{type = {"container", "logistic-container"}, area = area}) do P("   " .. x.name .. " @" .. x.position.x .. "," .. x.position.y .. ": " .. inv_s(x.get_inventory(defines.inventory.chest))) end
          local c = {}
          for _, x in pairs(s.find_entities_filtered{type = {"transport-belt", "underground-belt", "splitter"}, area = area}) do
            for i = 1, x.get_max_transport_line_index() do for _, it in pairs(x.get_transport_line(i).get_contents()) do c[it.name] = (c[it.name] or 0) + it.count end end
          end
          local r = {}; for k, v in pairs(c) do r[#r + 1] = k .. "=" .. v end
          P("   on belts: " .. table.concat(r, " "))
          local function netinfo(nm, items)
            local sf = st.surf[nm]; local pad = st.pads[nm]
            local net = pad.logistic_network or sf.find_logistic_network_by_position(pad.position, "player")
            local nets = game.forces.player.logistic_networks[sf.name] or {}
            local r = "   " .. nm .. " networks=" .. #nets .. " pad.logistic_network=" .. tostring(pad.logistic_network ~= nil) .. " by_position=" .. tostring(net ~= nil)
            for i, n in pairs(nets) do
              r = r .. " | net" .. i .. " cells=" .. #n.cells .. " robots=" .. n.available_logistic_robots .. "/" .. n.all_logistic_robots
              for _, it in pairs(items) do r = r .. " " .. it .. "=" .. n.get_item_count(it) end
            end
            P(r)
          end
          netinfo("gleba", {"spoilage", "agricultural-science-pack"})
          netinfo("fulgora", {"electromagnetic-science-pack"})
          local fs = st.surf.fulgora
          for _, x in pairs(fs.find_entities_filtered{name = "rocket-silo"}) do P("   fulgora silo parts=" .. x.rocket_parts .. " auto=" .. tostring(x.use_transitional_requests) .. " cargo: " .. inv_s(x.get_inventory(defines.inventory.rocket_silo_rocket))) end
          flush()
        end
      end
      if t % 300 == 0 then
        for _, list in pairs(st.chests) do
          for _, c in pairs(list) do
            local have = c.chest.get_item_count(c.item)
            local want = c.target - have
            if RATE and is_sci(c.item) then
              c.acc = (c.acc or 0) + RT(c.item) * 300 / 3600
              local n = math.floor(c.acc); c.acc = c.acc - n
              if n > want then count(st.lost, c.item, n - want); n = want end
              want = n
            end
            if want > 0 then c.chest.insert{name = c.item, count = want}; if is_sci(c.item) then count(st.made, c.item, want) end end
          end
        end
      end
      if t % 2 == 0 then
        for _, f in pairs(st.feeds) do
          if f.belt and f.belt.valid and #f.items > 0 then
            for lane = 1, 2 do
              local line = f.belt.get_transport_line(lane)
              if line.can_insert_at_back() then
                local pick
                for _ = 1, #f.items do
                  f.idx = f.idx % #f.items + 1
                  local it = f.items[f.idx]
                  if not RATE or f.acc[it] >= 4 then pick = it; break end
                end
                if pick and line.insert_at_back({name = pick, count = 4}, 4) then
                  if RATE then f.acc[pick] = f.acc[pick] - 4 end
                  count(st.made, pick, 4)
                end
              end
            end
            if RATE then
              for _, it in pairs(f.items) do
                f.acc[it] = f.acc[it] + RT(it) * 2 / 3600
                if f.acc[it] > RT(it) then count(st.lost, it, f.acc[it] - RT(it)); f.acc[it] = RT(it) end
              end
            end
          end
        end
      end
      if t % 10 == 0 then
        -- the return belt of the Gleba loop drops its spoilage, as a base that burns it would
        for _, f in pairs(st.feeds) do
          local n = f.planet
          for _, b in pairs(f.row) do
            if b.valid then for lane = 1, 2 do
              local r = b.get_transport_line(lane).remove_item{name = "spoilage", count = 100}
              if r > 0 then count(st.lost, "spoilage taken off the " .. n .. " loop", r) end
            end end
          end
        end
      end
      if TECH and t % 60 == 0 then run_labs(t) end
      if BIO and t % 60 == 0 then run_bio(t) end
      if t % 600 == 0 then
        -- labs on Nauvis: RATE of each science per minute, or everything that arrives
        local inv = st.pads.nauvis.get_inventory(defines.inventory.cargo_landing_pad_main)
        local quota = {}
        if tag:find("labs") then
          -- labs use every science at the same time: the scarcest one sets the pace
          local n = RATE and math.floor(RATE / 6 + 0.5) or 1e9
          for _, k in pairs({"automation", "logistic", "military", "chemical", "production", "utility", "space", "metallurgic", "agricultural", "electromagnetic"}) do
            local nm = k .. "-science-pack"
            n = math.min(n, inv.get_item_count(nm)); quota[nm] = 0
          end
          for nm in pairs(quota) do quota[nm] = n end
          if n == 0 then count(st.short, "minutes x10s with labs stopped", 1) end
        end
        for i = 1, ((TECH or BIO) and 0 or #inv) do
          local stack = inv[i]
          if stack.valid_for_read and is_sci(stack.name) then
            local nm = stack.name
            quota[nm] = quota[nm] or (tag:find("labs") and 0 or (RATE and math.floor(RATE / 6 + 0.5) or 1e9))
            local n = math.min(stack.count, quota[nm])
            if n > 0 then
              if nm == "agricultural-science-pack" then st.fresh.n = st.fresh.n + n; st.fresh.sum = st.fresh.sum + n * stack.spoil_percent end
              quota[nm] = quota[nm] - n; count(st.drained, nm, n)
              stack.count = stack.count - n
            end
          end
        end
        if RATE and not tag:find("labs") then for nm, q in pairs(quota) do if q > 0 then count(st.short, nm, q) end end end
        for _, e2 in pairs(st.pfs) do
          if e2.pf.valid then
            local s = e2.pf.surface
            if not e2.started and e2.pf.get_schedule().get_record_count() > 0 then
              local g = e2.pf.hub.get_signal({type = "virtual", name = "signal-green"}, defines.wire_connector_id.circuit_red) or 0
              local armed = true
              for _, x in pairs(s.find_entities_filtered{name = "gun-turret"}) do if x.get_item_count("firearm-magazine") == 0 then armed = false; break end end
              local why = (g > 0 and armed) and "ready" or (t >= WARMUP_MAX and ("FORCED green=" .. g .. " armed=" .. tostring(armed)) or nil)
              if why then e2.started = true; e2.pf.paused = false; P(string.format("START %s at minute %.0f: %s", e2.key, t / 3600, why)); flush() end
            end
            revive_all(s); fulfil(s)
            local a = e2.pf.hub.get_item_count("firearm-magazine")
            if not st.minammo[e2.key] or a < st.minammo[e2.key] then st.minammo[e2.key] = a end
          end
        end
      end
      if t % 3600 == 0 then
        -- the other pads use 20 % of what they hold each minute
        for n, pad in pairs(st.pads) do
          local inv = pad.get_inventory(defines.inventory.cargo_landing_pad_main)
          for _, it in pairs(inv.get_contents()) do
            if not it.name:find("science%-pack") then inv.remove{name = it.name, count = math.ceil(it.count * 0.2), quality = it.quality} end
          end
        end
      end
      if (t - 120) % 108000 == 0 or t == 18120 then
        local m = (t - 120) / 3600
        log("T7 minute " .. m)
        P(string.format("---- minute %d", m))
        for _, e2 in pairs(st.pfs) do P(pf_status(e2)) end
        local l = {}; for _, n in pairs(PLANETS) do l[#l + 1] = n .. "=" .. (st.launches[n] or 0) end
        P("  rockets launched: " .. table.concat(l, " "))
        for _, n in pairs(PLANETS) do
          local inv = st.pads[n].get_inventory(defines.inventory.cargo_landing_pad_main)
          local c, k = 0, 0; for _, it in pairs(inv.get_contents()) do c = c + it.count; k = k + 1 end
          P(string.format("  pad %-9s %d items of %d kinds", n, c, k))
        end
        local function line(title, tbl)
          local d = {}; for k, v in pairs(tbl) do d[#d + 1] = k:gsub("%-science%-pack", "") .. "=" .. math.floor(v) end
          table.sort(d); P("  " .. title .. ": " .. table.concat(d, " "))
        end
        if st.visits then line("science ship arrivals", st.visits) end
        if (TECH or BIO) and st.techuse then
          P(string.format("  labs working: %.0f %% of the time overall", 100 * st.labwork / st.labticks))
          if BIO and st.labst then
            local a = {}; for k, v in pairs(st.labst) do a[#a + 1] = k .. "=" .. v end; P("  labs not working, lab-seconds by status: " .. table.concat(a, " "))
            local b = {}; for k, v in pairs(st.padempty) do b[#b + 1] = k:gsub("%-science%-pack", "") .. "=" .. v end; P("  seconds with a needed science at 0 on the Nauvis pad: " .. table.concat(b, " "))
          end
          if BIO then P("  biolab speed bonus from modules and beacons " .. tostring(st.labspeed) .. " | research speed bonus " .. game.forces.player.laboratory_speed_modifier .. " | lab productivity bonus " .. game.forces.player.laboratory_productivity_bonus) end
          for k, v in pairs(st.techuse) do P(string.format("     %-40s researched %3.0f %% of the time, labs working %3.0f %% while selected", k, 100 * v.n / st.labticks, 100 * v.w / v.n)) end
        end
        line("science used on Nauvis (total)", st.drained)
        local per = {}; for k, v in pairs(st.drained) do per[k] = v / m end
        line("science used on Nauvis (per min)", per)
        line("science made on planets (total)", st.made)
        line("science not made, output full", st.lost)
        line("science missing on Nauvis", st.short)
        local stock = {}; local inv = st.pads.nauvis.get_inventory(defines.inventory.cargo_landing_pad_main)
        for _, it in pairs(inv.get_contents()) do if is_sci(it.name) or it.name == "spoilage" then stock[it.name] = (stock[it.name] or 0) + it.count end end
        line("Nauvis pad stock", stock)
        if st.fresh.n > 0 then P(string.format("  agricultural science: average spoil %.1f %% when used", 100 * st.fresh.sum / st.fresh.n)) end
        for k, v in pairs(st.deaths) do line("destroyed on " .. k, v) end
        flush()
      end
    end
  end)
  if not ok then P("ERROR " .. tostring(err)); flush(); script.finish_test(false) end
end)
