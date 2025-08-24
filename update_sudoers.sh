#/bin/bash
VERSION=1.1
cp -P /etc/sudoers /etc/sudoers.prepuppet.$VERSION
grep ^Defaults /etc/sudoers | grep requiretty >/dev/null
if [ $? != 0 ]
then
    sed -i "s/^Defaults.*requiretty/#Default requirestty/" /etc/sudoers
fi
