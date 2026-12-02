-- WoWSims Forever d0ab8659ea4c638e9f1a09710e77bb7655ac3399
local _, A = ...
A.Data.StatProfiles = {
    -- druid/balance/presets.ts • DefaultEpWeights
    ["Druid / Balance / Pre-BiS"]={class="DRUID", spec="Balance", weights={Intellect=0.23, Spirit=0.02, SpellDamage=1, ArcaneDamage=0.62, NatureDamage=0.38, HitRating=1.15, CritRating=0.72, HasteRating=1, MP5=0.08}},
    -- hunter/dps/presets.ts • WeaveEpWeights
    ["Hunter / Survival / Weave"]={class="HUNTER", spec="Survival", weights={Agility=1, Strength=0.22, Intellect=0.44, AttackPower=0.2, RangedAttackPower=0.2, HitRating=1.43, CritRating=0.83, HasteRating=0.82, MP5=0.12, MainHandDps=2.93, RangedDps=1.69}},
    -- hunter/dps/presets.ts • TurretEpWeights
    ["Hunter / Marksmanship / Turret"]={class="HUNTER", spec="Marksmanship", weights={Agility=1, Intellect=0.64, RangedAttackPower=0.34, HitRating=1.26, CritRating=0.87, HasteRating=0.75, MP5=0.41, RangedDps=3.29}},
    -- hunter/dps/presets.ts • MeleeEpWeights
    ["Hunter / Survival / Melee"]={class="HUNTER", spec="Survival", weights={Agility=1, Strength=0.41, Intellect=0.7, AttackPower=0.37, RangedAttackPower=0.15, HitRating=2.48, CritRating=1, HasteRating=0.91, MP5=0.23, MainHandDps=4.86, OffHandDps=1.18, RangedDps=0.27}},
    -- paladin/retribution/presets.ts • HolyShockEpWeights
    ["Paladin / Retribution / Holy Shock"]={class="PALADIN", spec="Retribution", weights={Strength=2.4, Agility=1.91, Intellect=1.77, SpellDamage=2.47, HolyDamage=2.06, SpellPiercing=0.84, AttackPower=1, HitRating=7.23, CritRating=3, HasteRating=2.73, ArmorPenetration=0.22, ExpertiseRating=4.81, MP5=0.01, MainHandDps=14.02, SchoolHitPercentHoly=13.5, RangedHitPercent=3.4000000000000004}},
    -- paladin/retribution/presets.ts • UnsealedWrathEpWeights
    ["Paladin / Retribution / Unsealed Wrath"]={class="PALADIN", spec="Retribution", weights={Strength=2.4, Agility=1.91, Intellect=1.48, SpellDamage=1.95, HolyDamage=1.59, SpellPiercing=0.66, AttackPower=1, HitRating=7.76, CritRating=2.74, HasteRating=3.53, ArmorPenetration=0.23, ExpertiseRating=5.45, MP5=0.01, MainHandDps=14.14, SchoolHitPercentHoly=5.1, RangedHitPercent=2.5}},
    -- priest/dps/presets.ts • ShadowEpWeights
    ["Priest / Shadow / Shadow"]={class="PRIEST", spec="Shadow", weights={Intellect=0.26, SpellDamage=1.0, ShadowDamage=1.0, SpellPiercing=2.49, HitRating=1.2, CritRating=0.99, HasteRating=-0.09, MP5=0.01}},
    -- priest/dps/presets.ts • SmiteEpWeights
    ["Priest / Discipline / Smite"]={class="PRIEST", spec="Discipline", weights={Intellect=0.58, SpellDamage=1.0, HolyDamage=0.81, ShadowDamage=0.19, Spirit=0.57, HitRating=0.37, CritRating=0.32, HasteRating=0.43, MP5=1.46}},
    -- priest/healer/presets.ts • DiscSingleTargetEpWeights
    ["Priest / Discipline / Disc Single-Target"]={class="PRIEST", spec="Discipline", weights={HealingPower=1.0, CritRating=0.7, HasteRating=0.15, Intellect=0.2, Spirit=0.15, MP5=0.4}},
    -- priest/healer/presets.ts • DiscRaidHealingEpWeights
    ["Priest / Discipline / Disc Raid Healing"]={class="PRIEST", spec="Discipline", weights={HealingPower=1.0, CritRating=0.48, HasteRating=0.1, Intellect=0.2, Spirit=0.1, MP5=0.19}},
    -- priest/healer/presets.ts • HolySingleTargetEpWeights
    ["Priest / Holy / Holy Single-Target"]={class="PRIEST", spec="Holy", weights={HealingPower=1.0, CritRating=0.3, HasteRating=0.5, Intellect=0.35, Spirit=0.3, MP5=0.6}},
    -- priest/healer/presets.ts • HolyRaidHealingEpWeights
    ["Priest / Holy / Holy Raid Healing"]={class="PRIEST", spec="Holy", weights={HealingPower=1.0, CritRating=0.23, HasteRating=0.48, Intellect=0.3, Spirit=0.25, MP5=0.6}},
    -- rogue/dps/presets.ts • EP_PRESET_COMBAT_SINISTER
    ["Rogue / Combat / Combat Sinister"]={class="ROGUE", spec="Combat", weights={Stamina=0.01, Agility=1.96, Strength=1.1, CritRating=1.7, HasteRating=1.72, HitRating=2.42, ExpertiseRating=2.55, ArmorPenetration=0.41, SpellPiercing=0.19, AttackPower=1.0, PhysicalDamage=7.97, MainHandDps=10.57, OffHandDps=2.93}},
    -- rogue/dps/presets.ts • EP_PRESET_COMBAT_DAGS
    ["Rogue / Combat / Combat Daggers"]={class="ROGUE", spec="Combat", weights={Stamina=0.01, Agility=1.95, Strength=1.1, CritRating=1.68, HasteRating=1.7, HitRating=2.35, ExpertiseRating=2.21, ArmorPenetration=0.43, SpellPiercing=0.21, AttackPower=1.0, PhysicalDamage=9.9, MainHandDps=10.18, OffHandDps=2.97}},
    -- rogue/dps/presets.ts • EP_PRESET_SUBTLETY
    ["Rogue / Subtlety / Subtlety"]={class="ROGUE", spec="Subtlety", weights={Stamina=0.01, Agility=1.93, Strength=1.1, CritRating=1.63, HasteRating=1.43, HitRating=2.12, ExpertiseRating=2.42, ArmorPenetration=0.33, SpellPiercing=0.16, AttackPower=1.0, PhysicalDamage=6.83, MainHandDps=10.47, OffHandDps=2.27}},
    -- rogue/dps/presets.ts • EP_PRESET_ASSASSINATION
    ["Rogue / Assassination / Assassination"]={class="ROGUE", spec="Assassination", weights={Stamina=0.01, Agility=2.06, Strength=1.1, CritRating=2.02, HasteRating=1.93, HitRating=2.8, ExpertiseRating=2.77, ArmorPenetration=0.4, SpellPiercing=0.65, AttackPower=1.0, PhysicalDamage=10.55, MainHandDps=8.44, OffHandDps=4.16}},
    -- shaman/elemental/presets.ts • DefaultEpWeights
    ["Shaman / Elemental / Default"]={class="SHAMAN", spec="Elemental", weights={Intellect=0.19, Spirit=0.02, SpellDamage=1, FireDamage=0.31, NatureDamage=0.69, SpellPiercing=1.81, HitRating=1.18, CritRating=0.61, HasteRating=1.23, MP5=0.04}},
    -- shaman/enhancement/presets.ts • PreBiSEpWeights
    ["Shaman / Enhancement / Pre-BiS"]={class="SHAMAN", spec="Enhancement", weights={Strength=2.2, Agility=1.32, Intellect=1.99, AttackPower=1, HitRating=5.2, CritRating=2.42, HasteRating=2.81, ExpertiseRating=3.5, ArmorPenetration=0.37, SpellDamage=1.27, NatureDamage=0.72, SpellPiercing=2.52, MainHandDps=14.18}},
    -- warrior/dps/presets.ts • PreBiSFuryEpWeights
    ["Warrior / Fury / Pre-BiS - Fury"]={class="WARRIOR", spec="Fury", weights={Strength=2.2, Agility=1.7, AttackPower=1, ArmorPenetration=0.39, HitRating=1.69, HasteRating=1.76, CritRating=2.26, ExpertiseRating=2.35, MainHandDps=12.59, OffHandDps=2.66}},
    -- warrior/dps/presets.ts • PreBiSArmsEpWeights
    ["Warrior / Arms / Pre-BiS - Arms"]={class="WARRIOR", spec="Arms", weights={Strength=2.2, Agility=1.76, AttackPower=1, ArmorPenetration=0.46, HitRating=5.03, HasteRating=1.29, CritRating=2.32, ExpertiseRating=1.57, MainHandDps=16.71, OffHandDps=0}},
    -- warrior/dps/presets.ts • PreBiSFury2HEpWeights
    ["Warrior / Fury / Pre-BiS - Fury 2H"]={class="WARRIOR", spec="Fury", weights={Strength=2.2, Agility=1.94, AttackPower=1, ArmorPenetration=0.46, HitRating=5.17, HasteRating=2.06, CritRating=2.55, ExpertiseRating=2.26, MainHandDps=13.89, OffHandDps=0}},
    -- warrior/protection/presets.ts • PreBiSOffensiveEpWeights
    ["Warrior / Protection / Pre-BiS - Offensive"]={class="WARRIOR", spec="Protection", weights={Stamina=1.15, Strength=0.62, Agility=0.56, AttackPower=0.27, HitRating=0.06, CritRating=0.43, HasteRating=0.29, ExpertiseRating=3.07, ArmorPenetration=0.12, DefenseRating=0.45, BlockRating=0, BlockValue=0.63, DodgeRating=0.23, ParryRating=0.22, Armor=0.05, BonusArmor=0.05, ArmorNoMods=0.05, MainHandDps=1.45}},
    -- warrior/protection/presets.ts • PreBiSBalancedEpWeights
    ["Warrior / Protection / Pre-BiS - Balanced"]={class="WARRIOR", spec="Protection", weights={Stamina=1.15, Strength=0.62, Agility=0.66, AttackPower=0.27, HitRating=0.04, CritRating=0.43, HasteRating=0.17, ExpertiseRating=2.35, ArmorPenetration=0.11, DefenseRating=0.53, BlockRating=0, BlockValue=0.76, DodgeRating=0.29, ParryRating=0.26, Armor=0.06, BonusArmor=0.06, ArmorNoMods=0.06, MainHandDps=1.42}},
    -- druid/feral_ep.ts • Cat
    ["Druid / Feral Cat / Hybrid reference"]={class="DRUID", spec="Feral Cat", weights={Strength=0.5942180657086884, Agility=0.6546615973907315, AttackPower=0.24378941350988748, FeralAttackPower=0.24313926679561954, HitRating=0.5211576370723761, CritRating=0.5057159311903373, HasteRating=0.39306887257711326, ArmorPenetration=0.07421506952196227, ExpertiseRating=0.49040516114181354, PhysicalDamage=1.8630615922745424, MainHandDps=2.142010195278739, FeralCombatSkill=5.326180320036634}},
    -- druid/feral_ep.ts • Bear
    ["Druid / Feral Bear / Hybrid reference"]={class="DRUID", spec="Feral Bear", weights={Strength=0.4860504938346992, Agility=0.4334793978220709, Stamina=1.0028749432917183, AttackPower=0.22093229824112756, FeralAttackPower=0.22093229824112756, HitRating=0.6879449708049289, CritRating=0.36326222397559405, HasteRating=0.3581301339921136, ArmorPenetration=0.08262889794633035, ExpertiseRating=1.775973949024296, DefenseRating=0.8758307060275772, DodgeRating=0.10739498989242388, Armor=0.1743755390508764, BonusArmor=0.17437553905087635, Health=0.07717112351322317, PhysicalDamage=1.3666857276700761, ArmorNoMods=0.03691185978147275, MainHandDps=3.0930521753757847, FeralCombatSkill=2.5478378284939915}},
}
