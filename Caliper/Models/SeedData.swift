import Foundation

// Reference data. Nutrient values are approximate (USDA-style) for a personal tracker.
enum Seed {
    // F(id, name, cat, unit, grams, kcal,p,c,f, fiber,sugar,satfat,sodium,potas,calcium,iron,mag,vitc,vitd,vita,b12)
    private static func F(_ id: String,_ n: String,_ cat: String,_ unit: String,_ g: Double,
        _ kcal: Double,_ p: Double,_ c: Double,_ f: Double,_ fiber: Double,_ sugar: Double,_ satfat: Double,
        _ sodium: Double,_ potas: Double,_ calcium: Double,_ iron: Double,_ mag: Double,_ vitc: Double,
        _ vitd: Double,_ vita: Double,_ b12: Double) -> FoodDef {
        FoodDef(id: id, n: n, cat: cat, unit: unit, grams: g, vals: [
            "kcal": kcal,"p": p,"c": c,"f": f,"fiber": fiber,"sugar": sugar,"satfat": satfat,
            "sodium": sodium,"potas": potas,"calcium": calcium,"iron": iron,"mag": mag,"vitc": vitc,
            "vitd": vitd,"vita": vita,"b12": b12])
    }

    static let foods: [FoodDef] = [
        // Protein
        F("chk_breast","Chicken breast, cooked","Protein","g",120, 165,31,0,3.6, 0,0,1.0, 74,256,15,1.0,29,0,0.1,9,0.3),
        F("chk_thigh","Chicken thigh, cooked","Protein","g",120, 209,26,0,10.9, 0,0,3.0, 88,230,12,1.3,23,0,0.1,18,0.6),
        F("beef90","Ground beef 90/10, cooked","Protein","g",120, 217,26,0,12, 0,0,4.8, 72,318,18,2.5,21,0,0.1,0,2.4),
        F("beef80","Ground beef 80/20, cooked","Protein","g",120, 254,26,0,17, 0,0,6.5, 76,300,22,2.6,20,0,0.1,0,2.5),
        F("steak","Sirloin steak, cooked","Protein","g",120, 206,29,0,9, 0,0,3.6, 55,370,18,2.6,27,0,0.1,0,1.5),
        F("pork_loin","Pork loin, cooked","Protein","g",120, 173,26,0,7, 0,0,2.5, 53,420,20,0.9,28,0.7,0.7,2,0.6),
        F("salmon","Salmon, cooked","Protein","g",120, 208,20,0,13, 0,0,3.1, 59,384,12,0.8,29,0,11,58,3.2),
        F("tuna","Tuna, canned in water","Protein","g",100, 116,26,0,0.8, 0,0,0.2, 247,237,11,1.3,28,0,1.7,5,2.5),
        F("tilapia","Tilapia, cooked","Protein","g",100, 128,26,0,2.7, 0,0,0.9, 56,380,14,0.7,34,0,3.1,0,1.9),
        F("shrimp","Shrimp, cooked","Protein","g",100, 99,24,0.2,0.3, 0,0,0.1, 111,259,70,0.5,39,0,0.1,54,1.5),
        F("egg","Whole egg","Protein","ea",50, 72,6.3,0.4,4.8, 0,0.2,1.6, 71,69,28,0.9,6,0,1.1,80,0.5),
        F("egg_white","Egg white","Protein","ea",33, 17,3.6,0.2,0.1, 0,0.2,0, 55,54,2,0,4,0,0,0,0.1),
        F("greek_yog","Greek yogurt, plain 0%","Protein","g",170, 59,10,3.6,0.4, 0,3.2,0.1, 36,141,110,0.1,11,0,0,2,0.8),
        F("skyr","Skyr / Icelandic yogurt","Protein","g",150, 63,11,4,0.2, 0,3.5,0.1, 50,150,120,0.1,12,0,0,4,0.6),
        F("cottage","Cottage cheese, 2%","Protein","g",120, 84,11,4.3,2.3, 0,4,1.4, 330,104,91,0.1,8,0,0,37,0.5),
        F("whey","Whey protein powder","Protein","ea",32, 120,24,3,1.5, 0,2,1, 60,160,120,0.3,25,0,1,0,0.6),
        F("casein","Casein protein powder","Protein","ea",33, 120,24,3,1, 0,2,0.6, 180,180,500,0.3,30,0,1,0,1.2),
        F("tofu","Firm tofu","Protein","g",100, 144,17,3,9, 2,0.6,1.3, 14,237,350,2.7,58,0.1,0,0,0),
        F("tempeh","Tempeh","Protein","g",100, 192,20,8,11, 0,0,2.2, 9,412,111,2.7,81,0,0,0,0.1),
        F("edamame","Edamame, shelled","Protein","g",100, 121,12,9,5, 5,2,0.6, 6,436,63,2.3,64,6,0,0,0),
        F("turkey","Ground turkey 93%, cooked","Protein","g",120, 176,22,0,9, 0,0,2.4, 80,250,24,1.3,24,0,0.2,0,1.1),
        F("deli_turkey","Deli turkey slices","Protein","g",56, 54,10,1.3,0.8, 0,0.7,0.2, 580,150,4,0.4,13,0,0.1,0,0.3),
        F("bacon","Bacon, cooked","Protein","ea",8, 43,3,0.1,3.3, 0,0,1.1, 185,51,1,0.1,2,0,0.1,0,0.1),
        // Carbs
        F("rice_w","White rice, cooked","Carb","g",150, 130,2.7,28,0.3, 0.4,0.1,0.1, 1,35,10,1.2,12,0,0,0,0),
        F("rice_b","Brown rice, cooked","Carb","g",150, 123,2.7,26,1, 1.6,0.4,0.2, 4,86,3,0.5,44,0,0,0,0),
        F("oats","Rolled oats, dry","Carb","g",40, 379,13,67,7, 10,1,1.2, 6,362,52,4.7,138,0,0,0,0),
        F("potato","Potato, baked","Carb","g",150, 93,2.5,21,0.1, 2.2,1.2,0, 10,535,15,1.1,28,9.6,0,0,0),
        F("sweet_potato","Sweet potato, baked","Carb","g",150, 90,2,21,0.1, 3.3,6.5,0, 36,475,38,0.7,27,19.6,0,961,0),
        F("pasta","Pasta, cooked","Carb","g",140, 158,6,31,0.9, 1.8,0.6,0.2, 1,44,7,1.3,18,0,0,0,0),
        F("bread_ww","Whole wheat bread","Carb","ea",32, 82,4,14,1.1, 1.9,1.6,0.2, 144,81,40,1.0,23,0,0,0,0),
        F("bagel","Bagel, plain","Carb","ea",98, 257,10,50,1.5, 2.1,5,0.3, 439,92,80,3.5,27,0,0,0,0),
        F("tortilla","Flour tortilla","Carb","ea",49, 150,4,24,4, 1.5,1,1.5, 390,70,60,1.6,12,0,0,0,0),
        F("quinoa","Quinoa, cooked","Carb","g",150, 120,4.4,21,1.9, 2.8,0.9,0.2, 7,172,17,1.5,64,0,0,0,0),
        F("black_beans","Black beans, cooked","Carb","g",120, 132,8.9,24,0.5, 8.7,0.3,0.1, 1,355,27,2.1,70,0,0,0,0),
        F("chickpeas","Chickpeas, cooked","Carb","g",120, 164,9,27,2.6, 7.6,4.8,0.3, 7,291,49,2.9,48,1.3,0,1,0),
        F("lentils","Lentils, cooked","Carb","g",120, 116,9,20,0.4, 7.9,1.8,0.1, 2,369,19,3.3,36,1.5,0,0,0),
        F("cereal","Breakfast cereal, flakes","Carb","g",40, 150,3,33,0.6, 3,10,0.1, 220,90,5,8,15,0,2,150,2),
        F("granola","Granola","Carb","g",50, 220,5,38,7, 4,12,1.5, 40,210,30,1.8,60,0,0,0,0),
        F("honey","Honey","Carb","ea",21, 64,0.1,17,0, 0,17,0, 1,11,1,0.1,0,0,0,0,0),
        F("milk2","Milk, 2%","Carb","g",240, 50,3.4,4.8,2, 0,5,1.3, 44,150,120,0,11,0,1.3,55,0.5),
        F("milk_skim","Milk, skim","Carb","g",240, 34,3.4,5,0.1, 0,5,0.1, 42,156,125,0,11,0,1.2,60,0.5),
        F("almond_milk","Almond milk, unsweetened","Carb","g",240, 15,0.6,0.6,1.2, 0.4,0,0.1, 72,67,188,0.3,7,0,1,21,0),
        // Fats / nuts / dairy
        F("almonds","Almonds","Fat","g",28, 579,21,22,50, 12.5,4.4,3.8, 1,733,269,3.7,270,0,0,0,0),
        F("walnuts","Walnuts","Fat","g",28, 654,15,14,65, 6.7,2.6,6.1, 2,441,98,2.9,158,1.3,0,0,0),
        F("peanut_butter","Peanut butter","Fat","ea",16, 588,25,20,50, 6,9,10, 17,649,49,1.9,168,0,0,0,0),
        F("olive_oil","Olive oil","Fat","ea",14, 884,0,0,100, 0,0,14, 2,1,1,0.6,0,0,0,0,0),
        F("butter","Butter","Fat","ea",14, 717,0.9,0.1,81, 0,0.1,51, 11,24,24,0,2,0,1.5,684,0.2),
        F("cheddar","Cheddar cheese","Fat","g",28, 403,25,1.3,33, 0,0.5,21, 621,98,710,0.7,28,0,0.6,265,1.1),
        F("mozzarella","Mozzarella, part-skim","Fat","g",28, 254,24,2.8,16, 0,1,10, 619,76,731,0.2,23,0,0.4,180,0.9),
        F("avocado","Avocado","Fat","ea",150, 160,2,9,15, 6.7,0.7,2.1, 7,485,12,0.6,29,10,0,7,0),
        F("dark_choc","Dark chocolate, 70%","Fat","g",30, 598,8,46,43, 11,24,24, 20,715,73,12,228,0,0,2,0),
        // Vegetables
        F("broccoli","Broccoli, cooked","Veg","g",100, 35,2.4,7,0.4, 3.3,1.4,0, 41,293,40,0.7,21,65,0,77,0),
        F("spinach","Spinach, raw","Veg","g",60, 23,2.9,3.6,0.4, 2.2,0.4,0.1, 79,558,99,2.7,79,28,0,469,0),
        F("mixed_greens","Mixed salad greens","Veg","g",60, 17,1.4,3,0.2, 1.8,0.9,0, 28,230,40,0.9,13,15,0,250,0),
        F("bell_pepper","Bell pepper","Veg","ea",120, 31,1,6,0.3, 2.1,4.2,0, 4,211,10,0.5,12,152,0,186,0),
        F("tomato","Tomato","Veg","ea",123, 22,1.1,4.8,0.2, 1.5,3.2,0, 6,292,12,0.3,14,17,0,51,0),
        F("carrot","Carrot","Veg","ea",61, 25,0.6,6,0.1, 1.7,2.9,0, 42,195,20,0.2,7,3.6,0,501,0),
        F("mushroom","Mushrooms","Veg","g",100, 22,3.1,3.3,0.3, 1,2,0, 5,318,3,0.5,9,2.1,0.2,0,0),
        F("asparagus","Asparagus, cooked","Veg","g",100, 22,2.4,4,0.2, 2,1.3,0, 14,224,23,0.9,14,7.7,0,100,0),
        // Fruit
        F("banana","Banana","Fruit","ea",118, 89,1.1,23,0.3, 2.6,12,0.1, 1,358,5,0.3,27,8.7,0,3,0),
        F("apple","Apple","Fruit","ea",182, 52,0.3,14,0.2, 2.4,10,0, 1,107,6,0.1,5,4.6,0,3,0),
        F("blueberries","Blueberries","Fruit","g",100, 57,0.7,14,0.3, 2.4,10,0, 1,77,6,0.3,6,9.7,0,3,0),
        F("strawberries","Strawberries","Fruit","g",100, 32,0.7,7.7,0.3, 2,4.9,0, 1,153,16,0.4,13,59,0,1,0),
        F("orange","Orange","Fruit","ea",131, 47,0.9,12,0.1, 2.4,9,0, 0,181,40,0.1,10,53,0,11,0),
        F("grapes","Grapes","Fruit","g",100, 69,0.7,18,0.2, 0.9,16,0.1, 2,191,10,0.4,7,3.2,0,3,0),
        F("mango","Mango","Fruit","g",100, 60,0.8,15,0.4, 1.6,14,0.1, 1,168,11,0.2,10,36,0,54,0),
        F("pineapple","Pineapple","Fruit","g",100, 50,0.5,13,0.1, 1.4,10,0, 1,109,13,0.3,12,48,0,3,0)
    ]

    private static func E(_ id: String,_ n: String,_ kind: String,_ m: String,_ alts: [String],
                          _ equip: String,_ cue: String,_ tips: [String]) -> ExerciseDef {
        ExerciseDef(id: id, n: n, kind: kind, muscle: m, alts: alts, equipment: equip, cue: cue, tips: tips)
    }
    static let exercises: [ExerciseDef] = [
        E("ng_chest_press","Neutral grip chest press","compound","Chest",["Barbell bench press","Machine chest press","Dumbbell press"],
          "Machine","Press the handles forward and together, stopping just short of lockout.",
          ["Set the seat so handles line up with mid-chest.","Keep shoulder blades pinned back and down.","Control the negative — 2 seconds down."]),
        E("chest_fly","Machine chest fly","isolation","Chest",["Cable fly","Pec deck","Dumbbell fly"],
          "Machine","Hug the arms together in a wide arc, squeezing the chest at the end.",
          ["Keep a slight bend in the elbows throughout.","Lead with the elbows, not the hands.","Pause and squeeze for a beat at the top."]),
        E("shoulder_press_top","Machine shoulder press (top half)","compound","Shoulders",["Dumbbell shoulder press","Smith press","Overhead press"],
          "Machine","Press overhead through the top half of the range to keep tension on the delts.",
          ["Don't fully lock out — keep delts loaded.","Ribs down, avoid arching the lower back.","Drive straight up, not forward."]),
        E("uni_lat_raise","Unilateral lateral raise","isolation","Shoulders",["Dumbbell lateral raise","Cable lateral raise","Machine lateral raise"],
          "Cable","Raise the arm out to the side to shoulder height, leading with the elbow.",
          ["Think of pouring water from a jug at the top.","No swinging — keep the torso still.","Slow, controlled lowering."]),
        E("cuff_tri_ext","Cuffed single-arm tricep ext","isolation","Triceps",["Rope pushdown","Single-arm pushdown","Overhead cable ext"],
          "Cable","Extend the arm down fully, keeping the elbow pinned to your side.",
          ["Lock out hard and squeeze the triceps.","Elbow stays fixed — only the forearm moves.","Full stretch at the top."]),
        E("cable_oh_ext","Cable overhead ext","isolation","Triceps",["Skullcrusher","Dumbbell overhead ext","EZ-bar ext"],
          "Cable","Press overhead from behind the head into a full lockout.",
          ["Get a deep stretch on the long head.","Keep upper arms pointing forward.","Don't flare the elbows out."]),
        E("wide_pulldown","Wide grip lat pulldown","compound","Back",["Pull-up","Neutral pulldown","Machine pulldown"],
          "Cable","Pull the bar to the upper chest, driving the elbows down and back.",
          ["Start by depressing the shoulder blades.","Lead with the elbows, not the hands.","Control the stretch at the top."]),
        E("iso_row","Neutral grip iso-lateral row","compound","Back",["Chest-supported row","T-bar row","Dumbbell row"],
          "Machine","Row the handles back, squeezing the shoulder blades together.",
          ["Keep the chest on the pad.","Pull with the back, not the biceps.","Pause at full contraction."]),
        E("cable_row","Seated cable row (close grip)","compound","Back",["Chest-supported row","Machine row","Barbell row"],
          "Cable","Row the handle to the stomach with an upright torso.",
          ["Don't lean back to move the weight.","Squeeze the shoulder blades at the end.","Big stretch forward each rep."]),
        E("straight_arm_pd","Straight-arm cable pulldown","isolation","Lats",["Cable lat prayer (cross-body)","Reverse-grip lat pulldown","Dumbbell pullover"],
          "Cable","Pull the bar down to your thighs with nearly straight arms.",
          ["Only the shoulders move — arms stay fixed.","Feel the lats take the load.","Slight forward lean from the hips."]),
        E("rear_delt_fly","Rear delt fly","isolation","Rear delts",["Reverse pec deck","Cable rear delt fly","Bent-over raise"],
          "Machine","Open the arms out and back, leading with the elbows.",
          ["Keep the chest supported.","Think about squeezing the rear delts.","Light weight, high control."]),
        E("preacher_curl","Machine preacher curl","isolation","Biceps",["EZ-bar preacher curl","Dumbbell preacher curl","Incline curl"],
          "Machine","Curl up with a full squeeze, lower under control to a full stretch.",
          ["Keep the upper arm flat on the pad.","Don't cut the bottom of the range short.","Squeeze hard at the top."]),
        E("reverse_curl","Cable reverse curl","isolation","Forearms",["EZ-bar reverse curl","Dumbbell reverse curl","Hammer curl"],
          "Cable","Curl with palms facing down to hit the forearms and brachialis.",
          ["Keep the wrists neutral and firm.","Elbows pinned to the sides.","Slow eccentric."]),
        E("reverse_pec","Reverse pec deck","isolation","Rear delts",["Cable rear delt fly","Bent-over raise","Rear delt machine"],
          "Machine","Sweep the arms out and back, squeezing the rear delts.",
          ["Chest stays on the pad.","Lead with the elbows.","Pause at full stretch of the rear delt."]),
        E("seated_leg_curl","Seated leg curl","isolation","Hamstrings",["Lying leg curl","Nordic curl","RDL"],
          "Machine","Curl the heels down and under, squeezing the hamstrings.",
          ["Keep the hips pinned to the seat.","Full range — all the way down.","Control the return, don't let it snap back."]),
        E("leg_press","Sled leg press","compound","Quads",["Hack squat","Barbell squat","Smith squat"],
          "Machine","Lower the sled under control, press through mid-foot to near lockout.",
          ["Knees track over the toes.","Don't let the lower back round at the bottom.","Deep but controlled — aim for thighs past parallel."]),
        E("leg_ext","Leg extension","isolation","Quads",["Sissy squat","Goblet squat","Hack squat"],
          "Machine","Extend the knees fully and squeeze the quads at the top.",
          ["Pause at the top for a beat.","Point toes slightly up.","Lower slowly for more tension."]),
        E("smith_sldl","Smith stiff-leg deadlift","compound","Hamstrings",["Romanian deadlift","Dumbbell RDL","Good morning"],
          "Smith","Hinge at the hips, sliding the bar down the legs to a deep stretch.",
          ["Push the hips back, not the knees forward.","Keep the bar close to the body.","Feel the hamstring stretch, then drive hips forward."]),
        E("hip_thrust","Hip thrust","compound","Glutes",["Glute bridge","Machine hip thrust","Cable pull-through"],
          "Barbell","Drive the hips up until the body is flat, squeezing the glutes hard.",
          ["Tuck the chin and keep ribs down.","Full lockout — squeeze for a beat.","Push through the heels."]),
        E("adductor","Machine adductor","isolation","Adductors",["Copenhagen plank","Cable adduction","Sumo squat"],
          "Machine","Squeeze the knees together against the pads, control the opening.",
          ["Sit tall against the back pad.","Full range on the stretch.","Pause when the pads meet."]),
        E("calf_raise","Leg-press calf raise","isolation","Calves",["Standing calf raise","Seated calf raise","Smith calf raise"],
          "Machine","Press up onto the toes for a full contraction, deep stretch at the bottom.",
          ["Pause at the top AND the bottom.","Full range — big stretch under load.","Don't bounce the reps."]),
        E("ab_crunch","Machine ab crunch","isolation","Abs",["Cable crunch","Hanging leg raise","Weighted crunch"],
          "Machine","Crunch the ribcage toward the pelvis, squeezing the abs.",
          ["Round the spine, don't just hip-flex.","Exhale hard at the contraction.","Control the return."])
    ]

    static let program: [ProgramDay] = [
        ProgramDay(dow: 0, name: "Rest", type: "rest", ex: []),
        ProgramDay(dow: 1, name: "Push", type: "train", ex: [
            .init(exId: "ng_chest_press", sets: 2, startLb: 140), .init(exId: "chest_fly", sets: 3, startLb: 145),
            .init(exId: "shoulder_press_top", sets: 2, startLb: 65), .init(exId: "uni_lat_raise", sets: 3, startLb: 110),
            .init(exId: "cuff_tri_ext", sets: 2, startLb: 30), .init(exId: "cable_oh_ext", sets: 2, startLb: 20)]),
        ProgramDay(dow: 2, name: "Pull", type: "train", ex: [
            .init(exId: "wide_pulldown", sets: 3, startLb: 120), .init(exId: "iso_row", sets: 3, startLb: 150),
            .init(exId: "cable_row", sets: 2, startLb: 120), .init(exId: "straight_arm_pd", sets: 2, startLb: 45),
            .init(exId: "rear_delt_fly", sets: 2, startLb: 15), .init(exId: "preacher_curl", sets: 3, startLb: 110),
            .init(exId: "reverse_curl", sets: 2, startLb: 40)]),
        ProgramDay(dow: 3, name: "Legs", type: "train", ex: [
            .init(exId: "seated_leg_curl", sets: 2, startLb: 135), .init(exId: "leg_press", sets: 3, startLb: 280),
            .init(exId: "leg_ext", sets: 2, startLb: 180), .init(exId: "smith_sldl", sets: 2, startLb: 145),
            .init(exId: "hip_thrust", sets: 2, startLb: 90), .init(exId: "adductor", sets: 1, startLb: 130),
            .init(exId: "calf_raise", sets: 2, startLb: 240), .init(exId: "ab_crunch", sets: 2, startLb: 80)]),
        ProgramDay(dow: 4, name: "Rest", type: "rest", ex: []),
        ProgramDay(dow: 5, name: "Upper", type: "train", ex: [
            .init(exId: "ng_chest_press", sets: 2, startLb: 100), .init(exId: "chest_fly", sets: 2, startLb: 145),
            .init(exId: "wide_pulldown", sets: 2, startLb: 115), .init(exId: "iso_row", sets: 2, startLb: 130),
            .init(exId: "uni_lat_raise", sets: 2, startLb: 60), .init(exId: "reverse_pec", sets: 2, startLb: 70),
            .init(exId: "cuff_tri_ext", sets: 2, startLb: 40), .init(exId: "preacher_curl", sets: 2, startLb: 50)]),
        ProgramDay(dow: 6, name: "Lower", type: "train", ex: [
            .init(exId: "seated_leg_curl", sets: 2, startLb: 135), .init(exId: "leg_press", sets: 3, startLb: 280),
            .init(exId: "leg_ext", sets: 2, startLb: 180), .init(exId: "smith_sldl", sets: 2, startLb: 145),
            .init(exId: "hip_thrust", sets: 2, startLb: 90), .init(exId: "adductor", sets: 1, startLb: 130),
            .init(exId: "calf_raise", sets: 2, startLb: 240), .init(exId: "ab_crunch", sets: 2, startLb: 80)])
    ]

    static let repRange: [String: (Int, Int)] = ["compound": (6, 10), "isolation": (10, 15)]
    static func exercise(_ id: String) -> ExerciseDef? { exercises.first { $0.id == id } }
    static func food(_ id: String) -> FoodDef? { foods.first { $0.id == id } }
}
