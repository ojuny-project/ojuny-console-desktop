{
  gamescope,
}:
gamescope.overrideAttrs (old: {
  patches = (old.patches or [ ]) ++ [
    ./0001-nvidia-alpha-composition.patch
    ./0002-steamcompmgr-fix-cursor-sprite-xtest.patch
  ];
})
