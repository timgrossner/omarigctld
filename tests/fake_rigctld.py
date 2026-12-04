#!/usr/bin/env python3
import argparse
import signal
import socket

parser = argparse.ArgumentParser()
parser.add_argument("-t", type=int, default=4532)
parser.add_argument("-T", default="0.0.0.0")
args, _ = parser.parse_known_args()
family = socket.AF_INET6 if ":" in args.T else socket.AF_INET
server = socket.socket(family, socket.SOCK_STREAM)
server.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
server.bind((args.T, args.t))
server.listen()
def stop(*_):
    server.close()
    raise SystemExit(0)
signal.signal(signal.SIGTERM, stop)
while True:
    try:
        conn, _ = server.accept()
    except OSError:
        break
    with conn:
        data = conn.recv(64).strip()
        if data == b"f":
            conn.sendall(b"7100000\n")
        elif data == b"m":
            conn.sendall(b"USB\n2400\n")
