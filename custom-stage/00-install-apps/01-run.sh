#!/bin/bash -e
on_chroot << EOF
echo "=========================================" > /etc/motd
echo "   WELCOME TO BASE PI BETA               " >> /etc/motd
echo "=========================================" >> /etc/motd
EOF
