{
  gamescope,
}:
gamescope.overrideAttrs (old: {
  patches = (old.patches or [ ]) ++ [ ./0001-nvidia-alpha-composition.patch ];
})
