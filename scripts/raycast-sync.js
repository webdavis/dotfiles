ObjC.import('AppKit')
ObjC.import('ApplicationServices')

const workspace = $.NSWorkspace.sharedWorkspace
const previous = workspace.frontmostApplication
const events = Application('System Events')
const raycast = events.processes.byName('Raycast')
const settings = raycast.windows.byName('Settings')
const bundle = 'com.raycast.macos'

function waitFor(read, message) {
  const deadline = Date.now() + 6500
  do {
    const result = read()
    if (result) return result
    $.NSRunLoop.currentRunLoop.runUntilDate($.NSDate.dateWithTimeIntervalSinceNow(0.15))
  } while (Date.now() < deadline)
  throw Error(message)
}

function front() {
  return ObjC.unwrap(workspace.frontmostApplication.bundleIdentifier) === bundle
}

function settingsActive() {
  $.NSRunLoop.currentRunLoop.runUntilDate($.NSDate.dateWithTimeIntervalSinceNow(0.02))
  return front() && settings.attributes.byName('AXMain').value()
}

function openSettings() {
  if (!raycast.exists() || !settings.exists()) {
    workspace.openURL($.NSURL.URLWithString('raycast://extensions/raycast/navigation/switch-windows'))
    waitFor(() => front() && raycast.windows.byName('Main Window').exists(), 'Could not open Raycast')
    events.keystroke(',', { using: 'command down' })
    waitFor(() => settings.exists(), 'Could not open Raycast Settings')
  }
  raycast.frontmost = true
  settings.actions.byName('AXRaise').perform()
  waitFor(settingsActive, 'Raycast Settings is not focused')
}

function attribute(element, name) {
  const value = Ref()
  if (!$.AXUIElementCopyAttributeValue(element, $('AX' + name), value)) {
    return ObjC.unwrap(ObjC.castRefToObject(value[0]))
  }
}

function find(element, role, matches, path = []) {
  if (attribute(element, 'Role') === role) {
    const name = String(attribute(element, 'Description') || attribute(element, 'Title') || '').replace(/\s+/g, ' ')
    if (matches(name)) return { element, name, path }
  }
  const children = attribute(element, 'Children') || []
  for (let i = 0; i < children.length; i++) {
    const match = find(children[i], role, matches, path.concat(i))
    if (match) return match
  }
}

function record(win, row, key) {
  const button = row.path.reduce((parent, index) => parent.uiElements[index], settings)
  button.actions.byName('AXScrollToVisible').perform()
  delay(0.35)
  const [x, y] = button.position()
  const [width] = button.size()
  const [left, top] = settings.position()
  const [w, h] = settings.size()
  if (!settingsActive() || button.name().replace(/\s+/g, ' ') !== row.name ||
      width !== 536 || x < left || x + width > left + w || y < top + 40 || y + 45 > top + h) {
    throw Error('Cannot safely target the Raycast hotkey field')
  }
  const point = $.CGPointMake(x + width - 115, y + 22)
  for (const type of [5, 1, 2]) {
    const event = $.CGEventCreateMouseEvent(null, type, point, 0)
    $.CGEventSetIntegerValueField(event, 1, 1)
    $.CGEventPost(0, event)
    delay(0.1)
  }
  waitFor(() => find(win, 'AXPopover', () => true), 'Raycast did not open its hotkey recorder')
  if (!settingsActive()) throw Error('Raycast lost focus before recording')
  const modifiers = ['control down', 'option down', 'command down']
  if (key !== '/') modifiers.push('shift down')
  events.keystroke(key, { using: modifiers })
}

function sync(win, key, { section, command }) {
  const link = waitFor(() => find(win, 'AXLink', name => name === section), `Missing Raycast section: ${section}`)
  $.AXUIElementPerformAction(link.element, $('AXPress'))
  const field = `Hotkey for ${command}`
  const read = () => find(win, 'AXButton', name => name.startsWith(command + ' ') && name.includes(field + ' '))
  const row = waitFor(read, `Missing Raycast command: ${section} / ${command}`)
  const chord = key === '/' ? 'Control Option Command /' : `Hyper ${key}`
  const matches = item => item && item.name.includes(`Edit ${field} ${chord} Clear Hotkey`)
  if (matches(row)) return
  if (!row.name.includes(`Add ${field} `)) throw Error(`${section} / ${command} already has a different hotkey`)
  record(win, row, key)
  waitFor(() => matches(read()), `Could not assign ${chord} to ${section} / ${command}. Check for conflicts.`)
  console.log(`Assigned Tab+${key.toUpperCase()} to ${section} / ${command}`)
}

if (!$.AXIsProcessTrusted()) throw Error('Allow Accessibility for the terminal running raycast-sync')
const alreadyOpen = raycast.exists() && settings.exists()
try {
  openSettings()
  const app = $.AXUIElementCreateApplication(raycast.unixId())
  const win = attribute(app, 'Windows').find(w => attribute(w, 'Title') === 'Settings')
  for (const key of Object.keys(shortcuts)) sync(win, key, shortcuts[key])
} finally {
  if (!alreadyOpen && raycast.exists() && settings.exists()) settings.buttons.whose({ subrole: 'AXCloseButton' })()[0].click()
  previous.activateWithOptions(0)
}
