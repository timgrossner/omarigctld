# OmaRigctld

A small Omarchy bar widget for configuring and controlling the local Hamlib `rigctld` daemon.

- Left-click the bar button to open the status/configuration popup.
- Right-click the bar button for a quick start/stop action.
- The popup reports running (including a matching process already started by the old Data2G/Ragtime controller), stopped, externally-running, or error state and can refresh status. While running, status queries show the current frequency and mode using Hamlib's read-only `f` and `m` commands.
- Configure the Hamlib model ID, serial device, speed, PTT type, TCP port, and bind address. Defaults match this machine's IC-7100 connection.
- The default bind address is `127.0.0.1`; change it only if you intend to expose rigctld to other hosts. Hamlib rigctld has no implemented password support.

Configuration and process state are stored in `$XDG_STATE_HOME/omarchy/plugins/omarigctld/` (or `~/.local/state/omarchy/plugins/omarigctld/`). The helper stops only a rigctld process it started or one whose radio/server arguments match this saved configuration; it leaves other listeners alone and reports them as external. Logs are written to `rigctld.log` in that state directory.

- `bin/omarigctld` provides JSON-output `status`, `config`, `set`, `start`, and `stop` subcommands for the widget.
- Requirements: `rigctld` from Hamlib and permission to read/write the configured radio device. The default device is the generic `/dev/ttyUSB0`; select the correct device for your radio in the popup.
- Run the local fake-daemon tests with `python3 -m unittest discover -s tests -v`.
- Install from this repository with `omarchy plugin add https://github.com/timgrossner/omarigctld.git --enable`, then place the bar widget with `omarchy bar put omarigctld --section right`.
