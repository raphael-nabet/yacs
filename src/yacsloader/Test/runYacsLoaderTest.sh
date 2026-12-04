#!/bin/bash
# Copyright (C) 2006-2026  CEA, EDF
#
# This library is free software; you can redistribute it and/or
# modify it under the terms of the GNU Lesser General Public
# License as published by the Free Software Foundation; either
# version 2.1 of the License, or (at your option) any later version.
#
# This library is distributed in the hope that it will be useful,
# but WITHOUT ANY WARRANTY; without even the implied warranty of
# MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the GNU
# Lesser General Public License for more details.
#
# You should have received a copy of the GNU Lesser General Public
# License along with this library; if not, write to the Free Software
# Foundation, Inc., 59 Temple Place, Suite 330, Boston, MA  02111-1307 USA
#
# See http://www.salome-platform.org/ or email : webmaster.salome@opencascade.com
#

# script used by "salome test" command

BASEDIR=`pwd`
if [ "`uname -s`" = "Darwin" ]; then
  # macOS: BSD mktemp has no --suffix option (the X's must end the template)
  TESTDIR=$(mktemp -d -t yacstest)
else
TESTDIR=$(mktemp -d --suffix=.yacstest)
fi
export TESTCOMPONENT_ROOT_DIR=${TESTDIR}

mkdir -p ${TESTDIR}/lib/salome
if [ "`uname -s`" = "Darwin" ]; then
  # macOS: CppContainer loads lib<Comp>Local.dylib
  LIBTEST=$BASEDIR/../runtime/lib/salome/libTestComponentLocal.dylib
else
LIBTEST=$BASEDIR/../runtime/lib/salome/libTestComponentLocal.so
fi
cp $LIBTEST ${TESTDIR}/lib/salome
LIBDIR=$BASEDIR/../lib

cp xmlrun.sh $TESTDIR
cp *.py $TESTDIR
ln -s $BASEDIR/samples $TESTDIR/samples
if [ "`uname -s`" = "Darwin" ]; then
  # macOS: echoSrv is not copied, its rpaths may be relative to its location
  # (@loader_path / @executable_path). ./echoSrv (launched by TestYacsLoader)
  # is a wrapper. It is a /bin/sh script: SIP removes DYLD_* when /bin/sh
  # starts, the wrapper sets DYLD_LIBRARY_PATH again.
  cat > $TESTDIR/echoSrv <<EOF
#!/bin/sh
DYLD_LIBRARY_PATH="\${YACS_TEST_DYLD_LIBRARY_PATH}" exec "$BASEDIR/echoSrv" "\$@"
EOF
  chmod +x $TESTDIR/echoSrv
else
cp $BASEDIR/echoSrv $TESTDIR
fi
cd $TESTDIR
if [ "`uname -s`" = "Darwin" ]; then
  # macOS: this script runs under /bin/bash (protected by SIP), so
  # DYLD_LIBRARY_PATH is usually empty here. LD_LIBRARY_PATH is not removed
  # by SIP (salomeContext fills it with the DYLD_LIBRARY_PATH paths).
  YACS_TEST_DYLD_LIBRARY_PATH=$LIBDIR
  for _dir in "$LD_LIBRARY_PATH" "$DYLD_LIBRARY_PATH"; do
    [ -n "$_dir" ] && YACS_TEST_DYLD_LIBRARY_PATH=$_dir:$YACS_TEST_DYLD_LIBRARY_PATH
  done
  export YACS_TEST_DYLD_LIBRARY_PATH
  DYLD_LIBRARY_PATH=$YACS_TEST_DYLD_LIBRARY_PATH LD_LIBRARY_PATH=$LD_LIBRARY_PATH:$LIBDIR $BASEDIR/TestYacsLoader
else
LD_LIBRARY_PATH=$LD_LIBRARY_PATH:$LIBDIR $BASEDIR/TestYacsLoader
fi
ret=$?
cd $BASEDIR
echo "exec status TestYacsLoader " $ret

exit $ret
