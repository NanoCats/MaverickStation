import {
  CheckboxInput,
  type Feature,
  FeatureColorInput,
  type FeatureNumeric,
  FeatureSliderInput,
  type FeatureToggle,
} from '../../base';

export const bimbo_intensity: FeatureNumeric = {
  name: 'Bimbo intensity',
  component: FeatureSliderInput,
};

export const bimbo_lipstick_color: Feature<string> = {
  name: 'Lipstick color',
  component: FeatureColorInput,
};

export const bimbo_hardcore: FeatureToggle = {
  name: 'HARDCORE (permanent, no cure)',
  description:
    'WARNING: about half a minute into the round the change takes you, and you are permanently bimbofied at full intensity: reality overwrite, outfit, ID and all. Nothing on the station can undo it.',
  component: CheckboxInput,
};
