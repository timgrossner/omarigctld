# OmaRigctld

OmaRigctld is an Omarchy bar widget for configuring and controlling Hamlib's `rigctld` daemon. It provides a compact status display and a popup for radio settings and daemon actions.

## Features

- Left-click the bar icon to open the status and configuration popup.
- Right-click the icon for a quick start/stop action.
- View daemon state, current frequency, and operating mode.
- Configure the Hamlib model ID, radio device, serial speed, PTT type, TCP port, and bind address.
- Detect an already-running matching `rigctld` process and distinguish it from an unrelated service on the configured endpoint.
- Store configuration and process state outside the plugin directory, so plugin updates do not overwrite them.

## Requirements

- Omarchy with shell plugins enabled.
- Hamlib's `rigctld` installed and available on `PATH` when you start the daemon.
- Permission to read and write the configured radio device.
- A radio supported by your installed Hamlib build and its correct model ID and connection settings.

OmaRigctld defaults to model ID `3070`, device `/dev/ttyUSB0`, serial speed `19200`, PTT type `RIG`, TCP port `4532`, and bind address `127.0.0.1`. These are starting values, not universal settings; confirm the correct model ID, device path, speed, and PTT configuration for your radio before starting it. The device field can use a stable path under `/dev/serial/by-id/` when available.

## Install

Install and enable the plugin from GitHub:

```sh
omarchy plugin add https://github.com/timgrossner/omarigctld.git --enable
omarchy bar put omarigctld --section right
```

Restart or reload the Omarchy shell if the widget does not appear:

```sh
omarchy restart shell
```

Use `omarchy plugin validate <plugin-folder>` to validate a local checkout.

## Use

Open the popup with a left-click. Edit the settings and choose **Save config** before starting if your radio differs from the defaults. Choose **Start** to launch `rigctld`, **Stop** to stop a plugin-owned or matching process, or **Refresh** to query status again. The bar icon also supports right-click start/stop.

The widget checks status periodically. When the configured service responds, it queries Hamlib's read-only `f` and `m` commands to display frequency and mode. It reports stopped, starting, running, matching, external, and error states separately.

## Network and process safety

The default bind address is loopback (`127.0.0.1`), which limits rigctld access to the local machine. Keep this setting unless remote control is intentional. If you bind to a network-facing address, other reachable hosts may be able to control the radio: rigctld does not provide password authentication in this plugin. Use appropriate network isolation or firewall rules; do not expose the control port to untrusted networks.

The helper does not stop arbitrary processes just because they use the selected port. It tracks processes it starts and can identify a matching `rigctld` by its radio and server arguments. An unrelated responding service is shown as external rather than treated as plugin-owned.

## Configuration and logs

Settings and runtime state are stored in:

```text
$XDG_STATE_HOME/omarchy/plugins/omarigctld/
```

If `XDG_STATE_HOME` is unset, the directory is:

```text
~/.local/state/omarchy/plugins/omarigctld/
```

The directory contains the saved configuration, owned-process state, lifecycle lock, and `rigctld.log`. Configuration and state files are written with owner-only permissions.

## Helper CLI

The widget's helper is `bin/omarigctld`. It emits JSON and supports these actions:

```sh
bin/omarigctld status
bin/omarigctld config
bin/omarigctld set --model 3070 --device /dev/ttyUSB0 \
  --speed 19200 --ptt-type RIG --port 4532 --listen-addr 127.0.0.1
bin/omarigctld start
bin/omarigctld stop
```

`set` validates values and saves them; starting additionally checks that the configured radio device exists and is readable and writable. The helper uses the same state directory as the widget.

## Tests

Run the local helper tests with:

```sh
python3 -m unittest discover -s tests -v
```

The tests use a fake loopback rigctld service and a temporary state directory. They verify status queries, saved-file permissions, invalid settings, and that stopping the plugin does not stop an unowned listener. They do not start a real radio or verify hardware behavior.

## License

MIT. See the repository's `manifest.json` for plugin metadata.
