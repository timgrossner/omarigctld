import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons
import qs.Ui as Ui

Ui.BarWidget {
  id: root
  moduleName: "omarigctld"

  property bool popupOpen: false
  property string state: "checking"
  property string message: "Checking rigctld…"
  property string frequencyText: ""
  property string modeText: ""
  property string modelText: "3070"
  property string deviceText: "/dev/ttyUSB0"
  property string speedText: "19200"
  property string portText: "4532"
  property string pttText: "RIG"
  property string listenText: "127.0.0.1"
  readonly property string helper: decodeURIComponent(Qt.resolvedUrl("bin/omarigctld").toString().replace(/^file:\/\//, ""))
  readonly property bool busy: actionProcess.running

  implicitWidth: statusRow.implicitWidth
  implicitHeight: statusRow.implicitHeight

  function refresh() {
    if (!statusProcess.running) statusProcess.running = true
  }

  function parseResult(raw) {
    try { return JSON.parse(raw || "{}") }
    catch (error) { return { error: "Invalid response from rigctld helper" } }
  }

  function setStatus(result) {
    if (result.ok) {
      message = "Configuration saved"
      return
    }
    if (result.error) {
      state = "error"
      message = result.error
      return
    }
    state = result.status || "unknown"
    frequencyText = ""
    modeText = ""
    if (result.config) {
      modelText = result.config.model || ""
      deviceText = result.config.device || ""
      speedText = result.config.speed || ""
      portText = result.config.port || ""
      pttText = result.config.ptt_type || ""
      listenText = result.config.listen_addr || "127.0.0.1"
    }
    if (state === "running" || state === "matching") {
      var frequencyHz = Number(result.frequency)
      frequencyText = isFinite(frequencyHz) && frequencyHz > 0
        ? (frequencyHz / 1000000).toFixed(6) + " MHz" : "Frequency unavailable"
      modeText = result.mode ? String(result.mode) : "Mode unavailable"
      message = "rigctld running · " + frequencyText + " · " + modeText
    }
    else if (state === "external") message = "rigctld responding externally on " + listenText + ":" + portText
    else if (state === "starting") message = "rigctld starting…"
    else message = "rigctld stopped"
  }

  function runAction(action) {
    if (actionProcess.running) return
    message = action === "start" ? "Starting rigctld…" : "Stopping rigctld…"
    actionProcess.command = [helper, action]
    actionProcess.running = true
  }

  function saveConfig() {
    if (actionProcess.running) return
    message = "Saving configuration…"
    actionProcess.command = [helper, "set",
      "--model", modelText,
      "--device", deviceText,
      "--speed", speedText,
      "--port", portText,
      "--ptt-type", pttText,
      "--listen-addr", listenText]
    actionProcess.running = true
  }

  function toggle() { popupOpen = !popupOpen }
  function close() { popupOpen = false }

  Component.onCompleted: refresh()

  Timer {
    interval: 3000
    repeat: true
    running: true
    onTriggered: root.refresh()
  }

  Process {
    id: statusProcess
    command: [root.helper, "status"]
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: root.setStatus(root.parseResult(text))
    }
    stderr: StdioCollector { waitForEnd: true }
    onExited: function(exitCode) {
      if (exitCode !== 0 && stderr.text) root.message = stderr.text
    }
  }

  Process {
    id: actionProcess
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: root.setStatus(root.parseResult(text))
    }
    stderr: StdioCollector { waitForEnd: true }
    onExited: function(exitCode) {
      if (exitCode !== 0 && stderr.text) {
        root.state = "error"
        root.message = stderr.text
      }
      Qt.callLater(root.refresh)
    }
  }

  Row {
    id: statusRow
    anchors.centerIn: parent
    spacing: Style.space(4)

    Ui.WidgetButton {
      id: button
      bar: root.bar
      text: "󰒓"
      foreground: root.state === "running" || root.state === "matching" || root.state === "external" ? "#4caf50" : "#f44336"
      useActiveColor: false
      active: false
      tooltipText: root.message
      onPressed: function(mouseButton) {
        if (mouseButton === Qt.RightButton) root.runAction(root.state === "running" || root.state === "matching" ? "stop" : "start")
        else root.toggle()
      }
    }

    Text {
      textFormat: Text.PlainText
      visible: root.state === "running" || root.state === "matching"
      text: root.frequencyText + (root.modeText ? " " + root.modeText : "")
      color: root.bar ? root.bar.foreground : Color.foreground
      font.family: root.bar ? root.bar.fontFamily : Style.font.family
      font.pixelSize: Style.font.bodySmall
      anchors.verticalCenter: parent.verticalCenter
    }
  }

  Ui.PopupCard {
    id: popup
    anchorItem: button
    bar: root.bar
    owner: root
    open: root.popupOpen
    contentWidth: popup.fittedContentWidth(Style.space(440))
    contentHeight: popup.fittedContentHeight(content.implicitHeight)

    Column {
      id: content
      width: parent.width
      spacing: Style.space(10)

      Text {
        textFormat: Text.PlainText
        text: "OmaRigctld"
        color: root.bar ? root.bar.foreground : Color.foreground
        font.family: root.bar ? root.bar.fontFamily : Style.font.family
        font.pixelSize: Style.font.subtitle
        font.bold: true
      }

      Text {
        width: parent.width
        textFormat: Text.PlainText
        text: root.message
        color: root.state === "error" ? Color.urgent : (root.bar ? root.bar.foreground : Color.foreground)
        font.family: root.bar ? root.bar.fontFamily : Style.font.family
        font.pixelSize: Style.font.bodySmall
        wrapMode: Text.Wrap
      }

      Row {
        spacing: Style.space(12)
        visible: root.state === "running" || root.state === "matching"
        Text {
          textFormat: Text.PlainText
          text: "Frequency  " + root.frequencyText
          color: root.bar ? root.bar.foreground : Color.foreground
          font.family: root.bar ? root.bar.fontFamily : Style.font.family
          font.pixelSize: Style.font.body
        }
        Text {
          textFormat: Text.PlainText
          text: "Mode  " + root.modeText
          color: root.bar ? root.bar.foreground : Color.foreground
          font.family: root.bar ? root.bar.fontFamily : Style.font.family
          font.pixelSize: Style.font.body
        }
      }

      Column {
        width: parent.width
        spacing: Style.space(7)

        Row {
          width: parent.width
          spacing: Style.space(8)
          Text { width: Style.space(100); height: modelField.height; verticalAlignment: Text.AlignVCenter; text: "Model ID"; color: root.bar ? root.bar.foreground : Color.foreground; font.family: Style.font.family; font.pixelSize: Style.font.bodySmall }
          Ui.TextField { id: modelField; width: parent.width - Style.space(108); text: root.modelText; onTextEdited: root.modelText = text; placeholderText: "3070" }
        }
        Row {
          width: parent.width
          spacing: Style.space(8)
          Text { width: Style.space(100); height: deviceField.height; verticalAlignment: Text.AlignVCenter; text: "Radio device"; color: root.bar ? root.bar.foreground : Color.foreground; font.family: Style.font.family; font.pixelSize: Style.font.bodySmall }
          Ui.TextField { id: deviceField; width: parent.width - Style.space(108); text: root.deviceText; onTextEdited: root.deviceText = text; placeholderText: "/dev/ttyUSB0" }
        }
        Row {
          width: parent.width
          spacing: Style.space(8)
          Text { width: Style.space(100); height: speedField.height; verticalAlignment: Text.AlignVCenter; text: "Serial speed"; color: root.bar ? root.bar.foreground : Color.foreground; font.family: Style.font.family; font.pixelSize: Style.font.bodySmall }
          Ui.TextField { id: speedField; width: parent.width - Style.space(108); text: root.speedText; onTextEdited: root.speedText = text; placeholderText: "19200" }
        }
        Row {
          width: parent.width
          spacing: Style.space(8)
          Text { width: Style.space(100); height: portField.height; verticalAlignment: Text.AlignVCenter; text: "TCP port"; color: root.bar ? root.bar.foreground : Color.foreground; font.family: Style.font.family; font.pixelSize: Style.font.bodySmall }
          Ui.TextField { id: portField; width: parent.width - Style.space(108); text: root.portText; onTextEdited: root.portText = text; placeholderText: "4532" }
        }
        Row {
          width: parent.width
          spacing: Style.space(8)
          Text { width: Style.space(100); height: pttField.height; verticalAlignment: Text.AlignVCenter; text: "PTT type"; color: root.bar ? root.bar.foreground : Color.foreground; font.family: Style.font.family; font.pixelSize: Style.font.bodySmall }
          Ui.TextField { id: pttField; width: parent.width - Style.space(108); text: root.pttText; onTextEdited: root.pttText = text; placeholderText: "RIG" }
        }
        Row {
          width: parent.width
          spacing: Style.space(8)
          Text { width: Style.space(100); height: listenField.height; verticalAlignment: Text.AlignVCenter; text: "Bind address"; color: root.bar ? root.bar.foreground : Color.foreground; font.family: Style.font.family; font.pixelSize: Style.font.bodySmall }
          Ui.TextField { id: listenField; width: parent.width - Style.space(108); text: root.listenText; onTextEdited: root.listenText = text; placeholderText: "127.0.0.1" }
        }
      }

      Row {
        spacing: Style.space(8)
        Ui.Button {
          text: "Save config"
          enabled: !root.busy
          onClicked: root.saveConfig()
        }
        Ui.Button {
          text: root.state === "running" || root.state === "matching" ? "Stop" : "Start"
          enabled: !root.busy && root.state !== "external" && root.state !== "starting"
          active: root.state === "running" || root.state === "matching"
          onClicked: root.runAction(root.state === "running" || root.state === "matching" ? "stop" : "start")
        }
        Ui.Button {
          text: "Refresh"
          enabled: !root.busy
          onClicked: root.refresh()
        }
      }

      Text {
        width: parent.width
        textFormat: Text.PlainText
        text: "Left-click the bar button for controls; right-click to start or stop."
        color: root.bar ? root.bar.foreground : Color.foreground
        opacity: 0.7
        font.family: root.bar ? root.bar.fontFamily : Style.font.family
        font.pixelSize: Style.font.caption
        wrapMode: Text.Wrap
      }
    }
  }
}
