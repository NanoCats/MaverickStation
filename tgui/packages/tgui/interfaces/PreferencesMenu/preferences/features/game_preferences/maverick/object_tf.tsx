import { CheckboxInput, type FeatureToggle } from '../../base';

export const object_tf_pref: FeatureToggle = {
  name: 'Object transformation',
  category: 'ERP',
  description: `
    Allows LustWish transformations. Liquid Latex coats you and mutes speech.
    The TF toolgun turns you into an object. OOC Safe Word reverses both.
    The cyborg cube changes you for the rest of the round. Its operator can
    name you and select your chassis, and your law requires you to obey them.
    Safe Word cannot reverse a cyborg conversion.
  `,
  component: CheckboxInput,
};
