-- ~/Library/Rime/lua/ime_state_bridge.lua
--
-- 放在 ascii_composer 之前：
--   F18 -> ctx:set_option("ascii_mode", true)  -> en
--   F19 -> ctx:set_option("ascii_mode", false) -> cn
--
-- option_update_notifier 捕获 Shift、Caps Lock、方案快捷键及上述强制动作，
-- 把真实状态写到 /tmp/rime-ime-state-$USER.state。

local M = {}

local function state_file_path()
  local user = os.getenv("USER") or "user"
  return "/tmp/rime-ime-state-" .. user .. ".state"
end

local function state_from_context(ctx)
  return ctx:get_option("ascii_mode") and "en" or "cn"
end

local function write_state(env, state)
  if state ~= "en" and state ~= "cn" then return false end
  -- 同值也写：Hammerspoon 强制恢复窗口时可收到一次明确确认。
  local file = io.open(env.state_file, "w")
  if not file then
    log.error("ime_state_bridge: cannot open " .. tostring(env.state_file))
    return false
  end
  file:write(state, "\n")
  file:flush()
  file:close()
  env.last_state = state
  return true
end

function M.init(env)
  env.state_file = state_file_path()
  env.last_state = nil
  env.option_connection = env.engine.context.option_update_notifier:connect(function(ctx, name)
    if name == "ascii_mode" then
      write_state(env, state_from_context(ctx))
    end
  end)
  write_state(env, state_from_context(env.engine.context))
end

function M.func(key, env)
  local repr = key:repr()
  local ctx = env.engine.context

  if repr == "F18" then
    ctx:set_option("ascii_mode", true)
    write_state(env, "en")
    return 1 -- kAccepted
  end

  if repr == "F19" then
    ctx:set_option("ascii_mode", false)
    write_state(env, "cn")
    return 1 -- kAccepted
  end

  return 2 -- kNoop
end

function M.fini(env)
  if env.option_connection then
    env.option_connection:disconnect()
    env.option_connection = nil
  end
end

return M
