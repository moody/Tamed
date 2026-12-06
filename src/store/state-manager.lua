local Addon = select(2, ...) ---@type Addon
local E = Addon:GetModule("Events")
local EventManager = Addon:GetModule("EventManager")
local Wux = Addon.Wux

--- @class StateManager
local StateManager = Addon:GetModule("StateManager")

local SAVED_VARIABLES_KEY = "__TAMED_ADDON_V2_SAVED_VARIABLES__"

-- ============================================================================
-- LuaCATS Annotations
-- ============================================================================

--- @class MinimapIconState
--- @field hide boolean

--- @class TamedState
--- @field minimapIcon MinimapIconState
--- @field npc_tooltips boolean
--- @field huntersOnly boolean

-- ============================================================================
-- ActionTypes
-- ============================================================================

local ActionTypes = {
  PATCH_MINIMAP_ICON = "minimapIcon/patch",
  SET_NPC_TOOLTIPS = "npcTooltips/set",
  SET_HUNTERS_ONLY = "huntersOnly/set",
}

-- ============================================================================
-- DefaultState
-- ============================================================================

--- @type TamedState
local DefaultState = {
  minimapIcon = { hide = false },
  npc_tooltips = true,
  huntersOnly = false,
}

-- ============================================================================
-- Store
-- ============================================================================

--- @type WuxStore<TamedState>
local _Store

-- Create store once the `Wow.PlayerLogin` event fires.
EventManager:Once(E.Wow.PlayerLogin, function()
  local reducer = Wux:CombineReducers({
    minimapIcon = Wux:CreatePatchReducer(ActionTypes.PATCH_MINIMAP_ICON, DefaultState.minimapIcon),
    npc_tooltips = Wux:CreatePayloadReducer(ActionTypes.SET_NPC_TOOLTIPS, DefaultState.npc_tooltips),
    huntersOnly = Wux:CreatePayloadReducer(ActionTypes.SET_HUNTERS_ONLY, DefaultState.huntersOnly),
  })

  _Store = Wux:CreateStore(reducer, Wux:ReadSavedVariables(SAVED_VARIABLES_KEY))
  _Store:ConnectSavedVariables(SAVED_VARIABLES_KEY)
  _Store:Subscribe(function(state) EventManager:Fire(E.StateUpdated, state) end)

  EventManager:Fire(E.StoreCreated)
  EventManager:Fire(E.StateUpdated)
end)

-- ============================================================================
-- StateManager
-- ============================================================================

--- Returns the underlying Wux store.
--- @return WuxStore<TamedState>
function StateManager:GetStore()
  return _Store
end

--- Returns the current state.
--- @return TamedState
function StateManager:GetState()
  return _Store:GetState()
end

--- Shallow-merges patch into the minimap icon's own state. Fields not
--- present in patch are left as-is.
--- @param patch table
function StateManager:PatchMinimapIcon(patch)
  _Store:Dispatch({ type = ActionTypes.PATCH_MINIMAP_ICON, payload = patch })
end

--- Sets whether NPC tooltips are shown.
--- @param value boolean
function StateManager:SetNpcTooltipsEnabled(value)
  _Store:Dispatch({ type = ActionTypes.SET_NPC_TOOLTIPS, payload = value })
end

--- Sets whether the minimap icon and NPC tooltips are hidden on characters that are not hunters.
--- @param value boolean
function StateManager:SetHuntersOnly(value)
  _Store:Dispatch({ type = ActionTypes.SET_HUNTERS_ONLY, payload = value })
end

do -- StateManager:IsMinimapIconShown(), StateManager:IsNpcTooltipsShown()
  --- Returns true if Hunters Only is off or the player is a hunter.
  --- @param state TamedState
  --- @return boolean
  local function isAllowedByHuntersOnly(state)
    return not state.huntersOnly or Addon.IS_HUNTER
  end

  --- Returns true if the minimap icon is enabled and not hidden by Hunters Only.
  --- @return boolean
  function StateManager:IsMinimapIconShown()
    local state = self:GetState()
    return not state.minimapIcon.hide and isAllowedByHuntersOnly(state)
  end

  --- Returns true if NPC tooltips are enabled and not hidden by Hunters Only.
  --- @return boolean
  function StateManager:IsNpcTooltipsShown()
    local state = self:GetState()
    return state.npc_tooltips and isAllowedByHuntersOnly(state)
  end
end
