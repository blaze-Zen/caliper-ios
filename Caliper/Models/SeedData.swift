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
        F("chk_breast","Chicken breast, cooked","Protein","g",120, 165,31,0,3.6, 0,0,1.0, 74,256,15,1.0,29,0,0.1,9,0.3),
        F("chk_thigh","Chicken thigh, cooked","Protein","g",120, 209,26,0,10.9, 0,0,3.0, 88,230,12,1.3,23,0,0.1,18,0.6),
        F("beef90","Ground beef 90/10, cooked","Protein","g",120, 217,26,0,12, 0,0,4.8, 72,318,18,2.5,21,0,0.1,0,2.4),
        F("salmon","Salmon, cooked","Protein","g",120, 208,20,0,13, 0,0,3.1, 59,384,12,0.8,29,0,11,58,3.2),
        F("tuna","Tuna, canned in water","Protein","g",100, 116,26,0,0.8, 0,0,0.2, 247,237,11,1.3,28,0,1.7,5,2.5),
        F("shrimp","Shrimp, cooked","Protein","g",100, 99,24,0.2,0.3, 0,0,0.1, 111,259,70,0.5,39,0,0.1,54,1.5),
        F("egg","Whole egg","Protein","ea",50, 72,6.3,0.4,4.8, 0,0.2,1.6, 71,69,28,0.9,6,0,1.1,80,0.5),
        F("egg_white","Egg white","Protein","ea",33, 17,3.6,0.2,0.1, 0,0.2,0, 55,54,2,0,4,0,0,0,0.1),
        F("greek_yog","Greek yogurt, plain 0%","Protein","g",170, 59,10,3.6,0.4, 0,3.2,0.1, 36,141,110,0.1,11,0,0,2,0.8),
        F("cottage","Cottage cheese, 2%","Protein","g",120, 84,11,4.3,2.3, 0,4,1.4, 330,104,91,0.1,8,0,0,37,0.5),
        F("whey","Whey protein powder","Protein","ea",32, 120,24,3,1.5, 0,2,1, 60,160,120,0.3,25,0,1,0,0.6),
        F("tofu","Firm tofu","Protein","g",100, 144,17,3,9, 2,0.6,1.3, 14,237,350,2.7,58,0.1,0,0,0),
        F("turkey","Ground turkey 93%, cooked","Protein","g",120, 176,22,0,9, 0,0,2.4, 80,250,24,1.3,24,0,0.2,0,1.1),
        F("rice_w","White rice, cooked","Carb","g",150, 130,2.7,28,0.3, 0.4,0.1,0.1, 1,35,10,1.2,12,0,0,0,0),
        F("rice_b","Brown rice, cooked","Carb","g",150, 123,2.7,26,1, 1.6,0.4,0.2, 4,86,3,0.5,44,0,0,0,0),
        F("oats","Rolled oats, dry","Carb","g",40, 379,13,67,7, 10,1,1.2, 6,362,52,4.7,138,0,0,0,0),
        F("potato","Potato, baked","Carb","g",150, 93,2.5,21,0.1, 2.2,1.2,0, 10,535,15,1.1,28,9.6,0,0,0),
        F("sweet_potato","Sweet potato, baked","Carb","g",150, 90,2,21,0.1, 3.3,6.5,0, 36,475,38,0.7,27,19.6,0,961,0),
        F("pasta","Pasta, cooked","Carb","g",140, 158,6,31,0.9, 1.8,0.6,0.2, 1,44,7,1.3,18,0,0,0,0),
        F("bread_ww","Whole wheat bread","Carb","ea",32, 82,4,14,1.1, 1.9,1.6,0.2, 144,81,40,1.0,23,0,0,0,0),
        F("quinoa","Quinoa, cooked","Carb","g",150, 120,4.4,21,1.9, 2.8,0.9,0.2, 7,172,17,1.5,64,0,0,0,0),
        F("black_beans","Black beans, cooked","Carb","g",120, 132,8.9,24,0.5, 8.7,0.3,0.1, 1,355,27,2.1,70,0,0,0,0),
        F("lentils","Lentils, cooked","Carb","g",120, 116,9,20,0.4, 7.9,1.8,0.1, 2,369,19,3.3,36,1.5,0,0,0),
        F("almonds","Almonds","Fat","g",28, 579,21,22,50, 12.5,4.4,3.8, 1,733,269,3.7,270,0,0,0,0),
        F("peanut_butter","Peanut butter","Fat","ea",16, 588,25,20,50, 6,9,10, 17,649,49,1.9,168,0,0,0,0),
        F("olive_oil","Olive oil","Fat","ea",14, 884,0,0,100, 0,0,14, 2,1,1,0.6,0,0,0,0,0),
        F("cheddar","Cheddar cheese","Fat","g",28, 403,25,1.3,33, 0,0.5,21, 621,98,710,0.7,28,0,0.6,265,1.1),
        F("avocado","Avocado","Fat","ea",150, 160,2,9,15, 6.7,0.7,2.1, 7,485,12,0.6,29,10,0,7,0),
        F("milk2","Milk, 2%","Carb","g",240, 50,3.4,4.8,2, 0,5,1.3, 44,150,120,0,11,0,1.3,55,0.5),
        F("broccoli","Broccoli, cooked","Veg","g",100, 35,2.4,7,0.4, 3.3,1.4,0, 41,293,40,0.7,21,65,0,77,0),
        F("spinach","Spinach, raw","Veg","g",60, 23,2.9,3.6,0.4, 2.2,0.4,0.1, 79,558,99,2.7,79,28,0,469,0),
        F("banana","Banana","Fruit","ea",118, 89,1.1,23,0.3, 2.6,12,0.1, 1,358,5,0.3,27,8.7,0,3,0),
        F("apple","Apple","Fruit","ea",182, 52,0.3,14,0.2, 2.4,10,0, 1,107,6,0.1,5,4.6,0,3,0),
        F("blueberries","Blueberries","Fruit","g",100, 57,0.7,14,0.3, 2.4,10,0, 1,77,6,0.3,6,9.7,0,3,0),
        F("orange","Orange","Fruit","ea",131, 47,0.9,12,0.1, 2.4,9,0, 0,181,40,0.1,10,53,0,11,0)
    ]

    private static func E(_ id: String,_ n: String,_ kind: String,_ m: String,_ alts: [String]) -> ExerciseDef {
        ExerciseDef(id: id, n: n, kind: kind, muscle: m, alts: alts)
    }
    static let exercises: [ExerciseDef] = [
        E("ng_chest_press","Neutral grip chest press","compound","Chest",["Barbell bench press","Machine chest press","Dumbbell press"]),
        E("chest_fly","Machine chest fly","isolation","Chest",["Cable fly","Pec deck","Dumbbell fly"]),
        E("shoulder_press_top","Machine shoulder press (top half)","compound","Shoulders",["Dumbbell shoulder press","Smith press","Overhead press"]),
        E("uni_lat_raise","Unilateral lateral raise","isolation","Shoulders",["Dumbbell lateral raise","Cable lateral raise","Machine lateral raise"]),
        E("cuff_tri_ext","Cuffed single-arm tricep ext","isolation","Triceps",["Rope pushdown","Single-arm pushdown","Overhead cable ext"]),
        E("cable_oh_ext","Cable overhead ext","isolation","Triceps",["Skullcrusher","Dumbbell overhead ext","EZ-bar ext"]),
        E("wide_pulldown","Wide grip lat pulldown","compound","Back",["Pull-up","Neutral pulldown","Machine pulldown"]),
        E("iso_row","Neutral grip iso-lateral row","compound","Back",["Chest-supported row","T-bar row","Dumbbell row"]),
        E("cable_row","Seated cable row (close grip)","compound","Back",["Chest-supported row","Machine row","Barbell row"]),
        E("straight_arm_pd","Straight-arm cable pulldown","isolation","Lats",["Cable lat prayer (cross-body)","Reverse-grip lat pulldown","Dumbbell pullover"]),
        E("rear_delt_fly","Rear delt fly","isolation","Rear delts",["Reverse pec deck","Cable rear delt fly","Bent-over raise"]),
        E("preacher_curl","Machine preacher curl","isolation","Biceps",["EZ-bar preacher curl","Dumbbell preacher curl","Incline curl"]),
        E("reverse_curl","Cable reverse curl","isolation","Forearms",["EZ-bar reverse curl","Dumbbell reverse curl","Hammer curl"]),
        E("reverse_pec","Reverse pec deck","isolation","Rear delts",["Cable rear delt fly","Bent-over raise","Rear delt machine"]),
        E("seated_leg_curl","Seated leg curl","isolation","Hamstrings",["Lying leg curl","Nordic curl","RDL"]),
        E("leg_press","Sled leg press","compound","Quads",["Hack squat","Barbell squat","Smith squat"]),
        E("leg_ext","Leg extension","isolation","Quads",["Sissy squat","Goblet squat","Hack squat"]),
        E("smith_sldl","Smith stiff-leg deadlift","compound","Hamstrings",["Romanian deadlift","Dumbbell RDL","Good morning"]),
        E("hip_thrust","Hip thrust","compound","Glutes",["Glute bridge","Machine hip thrust","Cable pull-through"]),
        E("adductor","Machine adductor","isolation","Adductors",["Copenhagen plank","Cable adduction","Sumo squat"]),
        E("calf_raise","Leg-press calf raise","isolation","Calves",["Standing calf raise","Seated calf raise","Smith calf raise"]),
        E("ab_crunch","Machine ab crunch","isolation","Abs",["Cable crunch","Hanging leg raise","Weighted crunch"])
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
