---@meta

---@class Pattern
pattern = {}

---Allows you to add bindings.
---@param keys string The key chord (e.g., "SUPER + Q")
---@param cb fun() The action to execute when triggered
---@param opts? table Additional bind options
function pattern.bind(keys, cb, opts) end

---Add a function to execute to this hook function list.
---@param hook_name "@start"|string The hook's name (e.g., "@start")
---@param cb fun() function to execute
function pattern.on(hook_name, cb) end

---Adding or updating a field to the configuration fragments.
---@param fragment table The configuration parameters to apply.
---What programs may do: `permissions = { screen = { "grim" }, lock = { "qs" } }`, see PermissionsConfig.
function pattern.config(fragment) end

---@class StyleConfig
---@field rounding? number Radius of the corners of windows, in pixels.
---@field blur? StyleBlurConfig What translucent windows show of what is behind them.
---@field shadow? StyleShadowConfig The shadow of windows.
---@field animations? StyleAnimationsConfig

---@class StyleAnimationsConfig
---@field enabled? boolean Turns all of them on or off; each may say otherwise. Layers only come on by their own name.
---@field windows_in? WindowAnimationConfig How a window opens.
---@field windows_out? WindowAnimationConfig How a window closes.
---@field windows_move? AnimationConfig
---@field layers_in? WindowAnimationConfig How panels, launchers and notifications appear, fade included. Off unless given.
---@field layers_out? WindowAnimationConfig How they go away. Off unless given.
---@field fade_in? AnimationConfig The opacity of windows that open or change focus.
---@field fade_out? AnimationConfig The opacity of windows that close.
---@field workspaces_in? AnimationConfig To another workspace.
---@field workspaces_out? AnimationConfig Back to the same one, after a swipe too short.

---Give it a spring, or a curve and a duration. A spring that is interrupted goes
---on from the speed it has; a curve starts anew.
---@class AnimationConfig
---@field enabled? boolean
---@field spring? "gentle"|"bouncy"|"stiff"|"slow"|SpringConfig
---@field curve? "linear"|"ease_in"|"ease_out"|"ease_in_out"|"bouncy"|number[] A name, or { x1, y1, x2, y2 } as in CSS's cubic-bezier().
---@field duration? number In milliseconds, for a curve only.

---@class WindowAnimationConfig: AnimationConfig
---@field style? "popin"|"fade"

---@class SpringConfig
---@field stiffness number The higher, the faster.
---@field damping number The lower, the more it bounces.
---@field mass? number 1 by default.

---@class StyleBlurConfig
---@field enabled? boolean
---@field radius? number How far it blurs, in pixels, as in CSS's blur().
---@field vibrancy? number How much stronger the colors behind get, 0 to 1.

---@class StyleShadowConfig
---@field enabled? boolean
---@field blur? number As in CSS's box-shadow, in pixels. 0 is a sharp edge.
---@field spread? number How much bigger than the window it is, in pixels.
---@field offset? number[] { x, y }, in pixels.
---@field color? number[] { r, g, b, a }, each 0 to 1.

---Who may do what. Nobody may, unless listed here. Programs are given as a path, or a
---name as in a shell; "*" is everyone. This keeps a program from doing it by itself,
---not from running one that may.
---
---It is for programs started after a change, except `windows`, `actions` and `private`,
---which change at once. The portal does not need any of it.
---@class PermissionsConfig
---@field screen? string[]|"*" To see the screen and its windows: grim, wf-recorder.
---@field windows? string[]|"*" To be told about windows, titles included, by the socket in $XDG_RUNTIME_DIR/pattern. Everyone is told about workspaces.
---@field actions? string[]|"*" To do what your keys do, by the other socket, except running commands. "pattern" is for `pattern ctl`, which any program can run.
---@field input? string[]|"*" To type and to move the pointer: wtype.
---@field clipboard? string[]|"*" To read and change the clipboard in the background: cliphist, wl-paste.
---@field input_method? string[]|"*" To get what you type and write in its place: fcitx5.
---@field lock? string[]|"*" To lock the screen, where you type your password.
---@field gamma? string[]|"*" To change the colors of the screen: wlsunset.
---@field default? string[]|"*" For those above that are not given.
---@field private? string[] Applications by their id, such as "org.keepassxc.KeePassXC", that are black in all screenshots, recordings and shared screens. All windows of that application are, and its menus.

---The lock screen, as `lock = { command = { "qs -p ~/.config/quickshell/Lock", "hyprlock" } }`.
---Pattern starts it for `pattern.actions.lock()`, and again should it crash: the screen
---stays locked until then, black. It may lock the screen without being in `permissions`.
---It must not go to the background.
---@class LockConfig
---@field command string|string[] The next ones are for when one does not work.
---@field permissions? string[] What else it may do, by the names of PermissionsConfig. hyprlock needs `{ "screen" }`.

---@class ScreenshotConfig
---@field directory? string Where they are saved. "Screenshots", in your pictures, by default. "~/" is your home.

---@class InputConfig
---@field kb_layout string The keyboard layout (e.g., "be", "us", "de").
---@field kb_variant string The keyboard layout variant (e.g., "oss").
---@field kb_model? string The hardware keyboard model.
---@field kb_rules? string Rules for the keyboard layout.
---@field repeat_rate? number Key repeat rate in Hz.
---@field repeat_delay? number Delay before key repeat begins, in milliseconds.
---@field sensitivity? number Pointer sensitivity multiplier, (-1.0..=1.0) 0 means no modification
---@field touchpad? InputTouchpadConfig Touchpad-specific configuration.
---@field gestures? InputGesturesConfig Gesture-specific configuration.

---@class InputTouchpadConfig
---@field natural_scroll? boolean Inverts the scroll direction to match physical movement.
---@field disable_while_typing? boolean Prevents touchpad input while the keyboard is active.

---@class InputGesturesConfig
---@field workspace_swipe_invert boolean Inverts the direction of workspace swipe gestures.
---@field workspace_swipe_threshold? number The delta threshold in pixels to trigger a workspace switch on swipe.

---Registering or updating a gesture (keyed by fingers count).
---@param config GestureConfig Gesture configuration parameters.
function pattern.gesture(config) end

---@class GestureConfig
---@field fingers number Number of fingers that trigger the gesture (required).
---@field direction? "horizontal"|"vertical" Direction to swipe.
---@field action? "workspace" Action to trigger upon completion.

---Execute a new shell command.
---@param cmd string The command to run (e.g., "seekr").
---@param opts? ExecOptions
function pattern.exec_cmd(cmd, opts) end

---@class ExecOptions
---@field permissions? string[] What this one process may do, by the names of PermissionsConfig: `{ "windows", "actions" }`. Others that run the same program may not, nor may what it starts. Of several commands in one, it is for the one after `exec`.

---Dispatch an action.
---@param action_cb fun() The action to execute.
function pattern.dispatch(action_cb) end

---@class DefinedActions
---Predefined actions.
pattern.actions = {}

---Focus a workspace directly
---@param opts {id?: number, workspace?: number, next?: boolean, previous?: boolean} Workspace focus options.
---@return fun() Callback function that performs the workspace focus action.
function pattern.actions.focus(opts) end

---@class DefinedWindowActions
---Defined window actions
pattern.actions.window = {}

---Close a window
---@param id? number Specify the window id or leave empty for the focused one
---@return fun() Callback function that performs the close action.
function pattern.actions.window.close(id) end

---Toggle or set window fullscreen
---@param opts? {id?: number, toggle?: boolean, value?: boolean} Fullscreen configuration options.
---@return fun() Callback function that performs the fullscreen action.
function pattern.actions.window.fullscreen(opts) end

---Move a window to a workspace
---@param opts {workspace: number, id?: number} Workspace move options (workspace is 1-indexed, id defaults to focused window).
---@return fun() Callback function that performs the move action.
function pattern.actions.window.move(opts) end

---Initiate window dragging with the mouse
---@return fun() Callback function that begins window dragging.
function pattern.actions.window.drag() end

---Initiate window resizing with the mouse
---@return fun() Callback function that begins window resizing.
function pattern.actions.window.resize() end

---@class DefinedWorkspaceActions
---Defined workspace actions
pattern.actions.workspace = {}

---Focus a workspace
---@param opts {id?: number, workspace?: number, next?: boolean, previous?: boolean} Workspace focus options.
---@return fun() Callback function that performs the workspace focus action.
function pattern.actions.workspace.focus(opts) end

---Quits the compositor.
---@return fun() Callback function that performs the quit action.
function pattern.actions.quit() end

---Action to execute a new shell command.
---@param cmd string The command to run (e.g., "seekr").
---@param opts? ExecOptions
---@return fun() Callback function that executes the given command.
function pattern.actions.exec_cmd(cmd, opts) end

---Locks the screen, with the command of LockConfig.
---@return fun()
function pattern.actions.lock() end

---Takes a screenshot, to a file and to the clipboard.
---
---`"select"`, the default, holds the screen still: drag for an area, or click for
---a window by itself, even if others cover it. Enter takes the whole screen,
---Escape and the right button nothing.
---@param opts? {mode?: "select"|"screen"|"window"} `"screen"` is the one with the pointer, `"window"` the one with the focus.
---@return fun() Callback function that takes the screenshot.
function pattern.actions.screenshot(opts) end

---Gives a key to a shortcut that an application offers, wherever the focus is.
---When one does, Pattern's log has the line to put here.
---@param opts {app?: string, id: string} Without an `app`, it is for that of any application.
---@return fun() Callback function that triggers the shortcut.
function pattern.actions.shortcut(opts) end

---Action to reload the configuration.
---@return fun() Callback function that performs the reload action.
function pattern.actions.reload_config() end
