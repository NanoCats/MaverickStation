import { CheckboxInput, type FeatureToggle } from '../../base';

export const object_tf_pref: FeatureToggle = {
  name: 'Object transformation',
  category: 'ERP',
  description: `
    Allows two LustWish transformations. The TF toolgun turns you into an
    object until you use Safe Word or are restored. The cyborg cube changes
    you for the rest of the round. Its operator can name you and select your
    chassis, and your law requires you to obey them. Safe Word cannot reverse
    a cyborg conversion.
  `,
  component: CheckboxInput,
};
