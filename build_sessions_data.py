import csv
import json

# Complete session database extracted from the Olympic Competition Schedule PDFs
# Each session: sport, venue, zone, session_code, date, games_day, session_type, description, start_time, end_time, default_excitement, est_cost_low, est_cost_high

sessions = [
    # 3x3 Basketball - Valley Complex 3, Valley Zone
    ("3x3 Basketball","Valley Complex 3","Valley","BK301","2028-07-16",2,"Preliminary","Men's & Women's Pool Round","14:00","16:00",4.5,25,50),
    ("3x3 Basketball","Valley Complex 3","Valley","BK302","2028-07-16",2,"Preliminary","Men's & Women's Pool Round","17:30","19:30",4.5,25,50),
    ("3x3 Basketball","Valley Complex 3","Valley","BK303","2028-07-16",2,"Preliminary","Men's & Women's Pool Round","21:00","23:00",4.5,25,50),
    ("3x3 Basketball","Valley Complex 3","Valley","BK304","2028-07-17",3,"Preliminary","Men's & Women's Pool Round","14:00","16:00",4.5,25,50),
    ("3x3 Basketball","Valley Complex 3","Valley","BK307","2028-07-18",4,"Preliminary","Men's & Women's Pool Round","14:00","16:00",4.5,25,50),
    ("3x3 Basketball","Valley Complex 3","Valley","BK316","2028-07-21",7,"Preliminary","Men's & Women's Play-In","14:00","16:00",4.5,30,60),
    ("3x3 Basketball","Valley Complex 3","Valley","BK317","2028-07-21",7,"Quarterfinal","Men's & Women's Quarterfinal","17:30","19:30",4.5,40,80),
    ("3x3 Basketball","Valley Complex 3","Valley","BK319","2028-07-22",8,"Semifinal","Men's & Women's Semifinal","17:00","19:00",4.5,50,100),
    ("3x3 Basketball","Valley Complex 3","Valley","BK320","2028-07-22",8,"Final","Men's & Women's Gold Medal Games","21:00","23:30",4.5,80,175),

    # Archery - Carson Stadium, Carson Zone
    ("Archery","Carson Stadium","Carson","ARC03","2028-07-21",7,"Final","Compound Mixed Team Finals","19:30","23:15",4.5,50,120),
    ("Archery","Carson Stadium","Carson","ARC09","2028-07-24",10,"Final","Recurve Men's Team Finals","19:30","23:10",4.5,50,120),
    ("Archery","Carson Stadium","Carson","ARC11","2028-07-25",11,"Final","Recurve Women's Team Finals","19:30","23:10",4.5,50,120),
    ("Archery","Carson Stadium","Carson","ARC13","2028-07-26",12,"Final","Recurve Mixed Team Finals","20:00","23:10",4.5,50,120),
    ("Archery","Carson Stadium","Carson","ARC15","2028-07-27",13,"Final","Recurve Men's Individual Finals","20:30","22:50",4.5,60,140),
    ("Archery","Carson Stadium","Carson","ARC17","2028-07-28",14,"Final","Recurve Women's Individual Finals","20:30","22:50",4.5,60,140),

    # Artistic Gymnastics - DTLA Arena, DTLA Zone
    ("Artistic Gymnastics","DTLA Arena","DTLA","GAR01","2028-07-15",1,"Preliminary","Men's Qualification 1","11:30","14:00",6.5,40,80),
    ("Artistic Gymnastics","DTLA Arena","DTLA","GAR02","2028-07-15",1,"Preliminary","Men's Qualification 2","15:30","18:00",6.5,40,80),
    ("Artistic Gymnastics","DTLA Arena","DTLA","GAR03","2028-07-15",1,"Preliminary","Men's Qualification 3","19:30","22:00",6.5,40,80),
    ("Artistic Gymnastics","DTLA Arena","DTLA","GAR04","2028-07-16",2,"Preliminary","Women's Qualification 1 and 2","09:45","13:35",6.5,40,80),
    ("Artistic Gymnastics","DTLA Arena","DTLA","GAR05","2028-07-16",2,"Preliminary","Women's Qualification 3","15:05","16:45",6.5,40,80),
    ("Artistic Gymnastics","DTLA Arena","DTLA","GAR06","2028-07-16",2,"Preliminary","Women's Qualification 4","18:15","19:55",6.5,40,80),
    ("Artistic Gymnastics","DTLA Arena","DTLA","GAR07","2028-07-16",2,"Preliminary","Women's Qualification 5","21:25","23:05",6.5,40,80),
    ("Artistic Gymnastics","DTLA Arena","DTLA","GAR08","2028-07-17",3,"Final","Men's Team Final","17:15","20:30",6.5,120,250),
    ("Artistic Gymnastics","DTLA Arena","DTLA","GAR09","2028-07-18",4,"Final","Women's Team Final","18:00","20:30",6.5,140,300),
    ("Artistic Gymnastics","DTLA Arena","DTLA","GAR10","2028-07-19",5,"Final","Men's All-Around Final","18:00","20:30",6.5,120,250),
    ("Artistic Gymnastics","DTLA Arena","DTLA","GAR11","2028-07-20",6,"Final","Women's All-Around Final","18:00","20:30",6.5,140,300),
    ("Artistic Gymnastics","DTLA Arena","DTLA","GAR12","2028-07-22",8,"Final","Men's/Women's Apparatus Finals","11:30","14:15",6.5,80,175),
    ("Artistic Gymnastics","DTLA Arena","DTLA","GAR13","2028-07-23",9,"Final","Men's/Women's Apparatus Finals","11:00","13:45",6.5,80,175),
    ("Artistic Gymnastics","DTLA Arena","DTLA","GAR14","2028-07-24",10,"Final","Men's/Women's Apparatus Finals","11:00","14:30",6.5,80,175),
    ("Artistic Gymnastics","DTLA Arena","DTLA","GAR15","2028-07-25",11,"Final","Mixed Team Final","16:00","18:30",6.5,80,175),

    # Athletics (Track & Field) - LA Memorial Coliseum, Exposition Park Zone
    ("Athletics (Track & Field)","LA Memorial Coliseum","Exposition Park","ATH01","2028-07-15",1,"Preliminary","100m Prelim, 800m R1, Shot Put Qual, 5000m R1, Pole Vault Qual","09:00","13:30",6.75,30,60),
    ("Athletics (Track & Field)","LA Memorial Coliseum","Exposition Park","ATH02","2028-07-15",1,"Final","Women's 100m FINAL, Men's 10,000m FINAL, Shot Put FINAL","17:00","20:15",6.75,100,225),
    ("Athletics (Track & Field)","LA Memorial Coliseum","Exposition Park","ATH03","2028-07-16",2,"Preliminary","Decathlon Day 1, Mixed 4x400m R1, Long Jump Qual","09:00","12:00",6.75,30,60),
    ("Athletics (Track & Field)","LA Memorial Coliseum","Exposition Park","ATH04","2028-07-16",2,"Final","Men's 100m FINAL, Mixed 4x400m FINAL, Hammer Throw FINAL","15:15","18:55",6.75,120,275),
    ("Athletics (Track & Field)","LA Memorial Coliseum","Exposition Park","ATH05","2028-07-17",3,"Final","Triple Jump FINAL, Decathlon events, 400m R1","09:00","14:00",6.75,60,125),
    ("Athletics (Track & Field)","LA Memorial Coliseum","Exposition Park","ATH06","2028-07-17",3,"Final","Pole Vault FINAL, Mixed 4x100m FINAL, Decathlon 1500m","16:30","19:30",6.75,80,175),
    ("Athletics (Track & Field)","LA Memorial Coliseum","Exposition Park","ATH07","2028-07-18",4,"Preliminary","Steeplechase R1, 110m Hurdles R1, Triple Jump Qual","09:30","12:10",6.75,30,60),
    ("Athletics (Track & Field)","LA Memorial Coliseum","Exposition Park","ATH08","2028-07-18",4,"Final","High Jump FINAL, 5000m FINAL, Discus FINAL, 800m FINAL","15:50","18:50",6.75,100,225),
    ("Athletics (Track & Field)","LA Memorial Coliseum","Exposition Park","ATH09","2028-07-19",5,"Final","3000m Steeplechase FINAL, repechages","09:35","12:00",6.75,40,80),
    ("Athletics (Track & Field)","LA Memorial Coliseum","Exposition Park","ATH10","2028-07-19",5,"Final","1500m FINAL, 400m Hurdles FINAL, Long Jump FINAL","16:00","18:40",6.75,100,225),
    ("Athletics (Track & Field)","LA Memorial Coliseum","Exposition Park","ATH11","2028-07-20",6,"Final","3000m Steeplechase FINAL, 800m R1","09:30","12:00",6.75,40,80),
    ("Athletics (Track & Field)","LA Memorial Coliseum","Exposition Park","ATH12","2028-07-20",6,"Final","400m Hurdles FINAL, Pole Vault FINAL, 200m Semifinal","15:30","18:30",6.75,100,225),
    ("Athletics (Track & Field)","LA Memorial Coliseum","Exposition Park","ATH13","2028-07-21",7,"Final","Heptathlon events, 5000m R1, Triple Jump FINAL","09:35","12:25",6.75,40,80),
    ("Athletics (Track & Field)","LA Memorial Coliseum","Exposition Park","ATH14","2028-07-21",7,"Final","200m FINAL, 110m Hurdles FINAL, 10,000m FINAL","16:15","19:20",6.75,100,225),
    ("Athletics (Track & Field)","LA Memorial Coliseum","Exposition Park","ATH15","2028-07-22",8,"Final","Long Jump FINAL, 400m FINAL, Heptathlon FINAL, 200m FINAL","14:05","18:15",6.75,110,250),
    ("Athletics (Track & Field)","LA Memorial Coliseum","Exposition Park","ATH16","2028-07-23",9,"Final","800m FINAL, 1500m FINAL, High Jump FINAL, 4x100m FINAL","15:40","18:15",6.75,110,250),
    ("Athletics (Track & Field)","LA Memorial Coliseum","Exposition Park","ATH17","2028-07-24",10,"Final","5000m FINAL, 100m Hurdles FINAL, 4x400m FINALS","16:25","18:15",6.75,110,250),
    ("Athletics (Marathon)","Venice Beach Boardwalk","Venice","ATH19","2028-07-29",15,"Final","Women's Marathon","07:15","10:15",6.75,0,30),
    ("Athletics (Marathon)","Venice Beach Boardwalk","Venice","ATH20","2028-07-30",16,"Final","Men's Marathon","07:15","10:15",6.75,0,30),

    # Badminton - Galen Center, Exposition Park Zone
    ("Badminton","Galen Center","Exposition Park","BDM01","2028-07-15",1,"Preliminary","Group Play Stage (all events)","08:00","12:15",4.5,25,50),
    ("Badminton","Galen Center","Exposition Park","BDM19","2028-07-21",7,"Final","Mixed Doubles Gold + Women's Doubles SF","08:00","13:05",4.5,50,120),
    ("Badminton","Galen Center","Exposition Park","BDM21","2028-07-22",8,"Final","Women's Doubles Gold","08:00","10:45",4.5,50,120),
    ("Badminton","Galen Center","Exposition Park","BDM23","2028-07-23",9,"Final","Men's Doubles Gold + Men's Singles SF","08:00","11:35",4.5,50,120),
    ("Badminton","Galen Center","Exposition Park","BDM25","2028-07-24",10,"Final","Men's Singles Gold","08:00","10:45",4.5,60,140),
    ("Badminton","Galen Center","Exposition Park","BDM26","2028-07-24",10,"Final","Women's Singles Gold","20:30","23:15",4.5,60,140),

    # Baseball - Dodger Stadium, DTLA Zone
    ("Baseball","Dodger Stadium","DTLA","BSB01","2028-07-13",-1,"Preliminary","Men's Opening Round","11:00","14:00",4.5,30,60),
    ("Baseball","Dodger Stadium","DTLA","BSB03","2028-07-15",1,"Preliminary","Men's Opening Round","11:00","14:00",4.5,30,60),
    ("Baseball","Dodger Stadium","DTLA","BSB04","2028-07-15",1,"Preliminary","Men's Opening Round","19:00","22:00",4.5,30,60),
    ("Baseball","Dodger Stadium","DTLA","BSB09","2028-07-18",4,"Semifinal","Men's Semifinal","11:00","14:00",4.5,50,100),
    ("Baseball","Dodger Stadium","DTLA","BSB11","2028-07-19",5,"Bronze","Men's Bronze Medal Game","11:00","14:00",4.5,50,100),
    ("Baseball","Dodger Stadium","DTLA","BSB12","2028-07-19",5,"Final","Men's Gold Medal Game","19:00","22:30",4.5,70,150),

    # Basketball - Intuit Dome, Inglewood Zone
    ("Basketball","Intuit Dome","Inglewood","BKB07","2028-07-15",1,"Preliminary","Men's Group Phase (2 Games)","12:00","16:15",4.5,40,80),
    ("Basketball","Intuit Dome","Inglewood","BKB10","2028-07-16",2,"Preliminary","Women's Group Phase (2 Games)","12:00","16:15",4.5,40,80),
    ("Basketball","Intuit Dome","Inglewood","BKB28","2028-07-22",8,"Quarterfinal","Women's Quarterfinal","13:00","15:00",4.5,60,130),
    ("Basketball","Intuit Dome","Inglewood","BKB32","2028-07-24",10,"Quarterfinal","Men's Quarterfinal","13:00","15:00",4.5,60,130),
    ("Basketball","Intuit Dome","Inglewood","BKB36","2028-07-26",12,"Semifinal","Women's Semifinal","16:00","18:00",4.5,80,175),
    ("Basketball","Intuit Dome","Inglewood","BKB38","2028-07-27",13,"Semifinal","Men's Semifinal","16:00","18:00",4.5,80,175),
    ("Basketball","Intuit Dome","Inglewood","BKB42","2028-07-29",15,"Final","Women's Gold Medal Game","16:00","18:15",4.5,120,275),
    ("Basketball","Intuit Dome","Inglewood","BKB43","2028-07-30",16,"Final","Men's Gold Medal Game","12:45","15:00",4.5,120,275),

    # Beach Volleyball - Alamitos Beach Stadium, Long Beach Zone
    ("Beach Volleyball","Alamitos Beach Stadium","Long Beach","VBV01","2028-07-15",1,"Preliminary","Preliminaries (3 Matches)","09:00","12:00",7.0,20,45),
    ("Beach Volleyball","Alamitos Beach Stadium","Long Beach","VBV02","2028-07-15",1,"Preliminary","Preliminaries (4 Matches)","14:00","18:00",7.0,25,55),
    ("Beach Volleyball","Alamitos Beach Stadium","Long Beach","VBV03","2028-07-15",1,"Preliminary","Preliminaries (3 Matches)","20:00","23:00",7.0,20,45),
    ("Beach Volleyball","Alamitos Beach Stadium","Long Beach","VBV04","2028-07-16",2,"Preliminary","Preliminaries (3 Matches)","09:00","12:00",7.0,20,45),
    ("Beach Volleyball","Alamitos Beach Stadium","Long Beach","VBV06","2028-07-16",2,"Preliminary","Preliminaries (3 Matches)","20:00","23:00",7.0,20,45),
    ("Beach Volleyball","Alamitos Beach Stadium","Long Beach","VBV07","2028-07-17",3,"Preliminary","Preliminaries (3 Matches)","09:00","12:00",7.0,20,45),
    ("Beach Volleyball","Alamitos Beach Stadium","Long Beach","VBV10","2028-07-18",4,"Preliminary","Preliminaries (3 Matches)","09:00","12:00",7.0,20,45),
    ("Beach Volleyball","Alamitos Beach Stadium","Long Beach","VBV13","2028-07-19",5,"Preliminary","Preliminaries (3 Matches)","09:00","12:00",7.0,20,45),
    ("Beach Volleyball","Alamitos Beach Stadium","Long Beach","VBV16","2028-07-20",6,"Preliminary","Preliminaries (3 Matches)","09:00","12:00",7.0,20,45),
    ("Beach Volleyball","Alamitos Beach Stadium","Long Beach","VBV19","2028-07-21",7,"Preliminary","Preliminaries (3 Matches)","09:00","12:00",7.0,20,45),
    ("Beach Volleyball","Alamitos Beach Stadium","Long Beach","VBV22","2028-07-22",8,"Preliminary","Preliminaries (2 Matches)","09:00","11:00",7.0,20,40),
    ("Beach Volleyball","Alamitos Beach Stadium","Long Beach","VBV24","2028-07-23",9,"Preliminary","Round of 16 (2 Matches)","09:00","11:00",7.0,25,55),
    ("Beach Volleyball","Alamitos Beach Stadium","Long Beach","VBV26","2028-07-23",9,"Preliminary","Round of 16 (2 Matches)","17:00","19:00",7.0,25,55),
    ("Beach Volleyball","Alamitos Beach Stadium","Long Beach","VBV28","2028-07-24",10,"Preliminary","Round of 16 (2 Matches)","09:00","11:00",7.0,25,55),
    ("Beach Volleyball","Alamitos Beach Stadium","Long Beach","VBV32","2028-07-25",11,"Quarterfinal","Quarterfinal","13:00","15:00",7.0,50,110),
    ("Beach Volleyball","Alamitos Beach Stadium","Long Beach","VBV33","2028-07-25",11,"Quarterfinal","Quarterfinal","20:00","22:00",7.0,50,110),
    ("Beach Volleyball","Alamitos Beach Stadium","Long Beach","VBV36","2028-07-27",13,"Semifinal","Semifinal","13:00","15:00",7.0,60,130),
    ("Beach Volleyball","Alamitos Beach Stadium","Long Beach","VBV37","2028-07-27",13,"Semifinal","Semifinal","20:00","22:00",7.0,60,130),
    ("Beach Volleyball","Alamitos Beach Stadium","Long Beach","VBV38","2028-07-28",14,"Final","Women's Bronze + Gold Medal Matches","15:30","18:30",7.0,80,200),
    ("Beach Volleyball","Alamitos Beach Stadium","Long Beach","VBV39","2028-07-29",15,"Final","Men's Bronze + Gold Medal Matches","19:00","22:00",7.0,80,200),

    # BMX - Valley Zone
    ("BMX Freestyle","Valley Complex 1","Valley","BMF01","2028-07-28",14,"Preliminary","Men's & Women's Park Qualification","10:30","13:30",4.5,25,50),
    ("BMX Freestyle","Valley Complex 1","Valley","BMF02","2028-07-29",15,"Final","Men's & Women's Park Final","10:30","13:50",4.5,40,90),
    ("BMX Racing","Valley Complex 4","Valley","BMX02","2028-07-16",2,"Final","Men's & Women's Final","10:30","13:00",4.5,40,90),

    # Boxing - Peacock Theater (prelims) / DTLA Arena (finals)
    ("Boxing","Peacock Theater","DTLA","BOX01","2028-07-15",1,"Preliminary","Multiple weight classes Round of 32","12:00","14:30",4.5,25,50),
    ("Boxing","DTLA Arena","DTLA","BOX18","2028-07-27",13,"Final","Women's 70kg FINAL + Semifinals","12:00","14:00",4.5,60,140),
    ("Boxing","DTLA Arena","DTLA","BOX23","2028-07-29",15,"Final","Women's 54kg/60kg FINAL, Men's 60kg/80kg FINAL","18:00","20:00",4.5,70,160),
    ("Boxing","DTLA Arena","DTLA","BOX24","2028-07-30",16,"Final","Women's 57kg/75kg FINAL, Men's 65kg/70kg FINAL","12:00","14:00",4.5,70,160),

    # Canoe Slalom - OKC Zone
    ("Canoe Slalom","OKC Whitewater Center","OKC","CSL02","2028-07-15",1,"Final","Women's Kayak Single Final","08:00","11:10",4.5,40,90),
    ("Canoe Slalom","OKC Whitewater Center","OKC","CSL03","2028-07-16",2,"Final","Men's Kayak Single Final","07:00","10:10",4.5,40,90),
    ("Canoe Slalom","OKC Whitewater Center","OKC","CSL09","2028-07-22",8,"Final","Kayak Cross Finals","07:00","09:20",4.5,40,90),

    # Climbing - Long Beach Zone
    ("Climbing","Long Beach Climbing Theater","Long Beach","CLB05","2028-07-26",12,"Final","Speed Finals","09:00","10:30",4.5,50,120),
    ("Climbing","Long Beach Climbing Theater","Long Beach","CLB07","2028-07-27",13,"Final","Men's Boulder Final","09:00","10:55",4.5,50,120),
    ("Climbing","Long Beach Climbing Theater","Long Beach","CLB08","2028-07-28",14,"Final","Women's Boulder Final","09:00","10:55",4.5,50,120),
    ("Climbing","Long Beach Climbing Theater","Long Beach","CLB09","2028-07-28",14,"Final","Men's Lead Final","13:45","15:00",4.5,50,120),
    ("Climbing","Long Beach Climbing Theater","Long Beach","CLB10","2028-07-29",15,"Final","Women's Lead Final","09:30","10:45",4.5,50,120),

    # Cricket - Pomona Zone
    ("Cricket","Fairgrounds Cricket Stadium","Pomona","CKT13","2028-07-19",5,"Bronze","Women's Bronze Medal Match","09:00","12:30",4.5,30,60),
    ("Cricket","Fairgrounds Cricket Stadium","Pomona","CKT14","2028-07-20",6,"Final","Women's Gold Medal Match","09:00","13:00",4.5,50,100),
    ("Cricket","Fairgrounds Cricket Stadium","Pomona","CKT27","2028-07-28",14,"Bronze","Men's Bronze Medal Match","09:00","12:30",4.5,30,60),
    ("Cricket","Fairgrounds Cricket Stadium","Pomona","CKT28","2028-07-29",15,"Final","Men's Gold Medal Match","09:00","13:00",4.5,50,100),

    # Cycling Road
    ("Cycling Road","TBD","TBD","CRD01","2028-07-19",5,"Final","Time Trial Finals","10:30","14:35",4.5,0,25),
    ("Cycling Road","Venice Beach Boardwalk","Venice","CRD02","2028-07-22",8,"Final","Women's Road Race","11:30","16:15",4.5,0,25),
    ("Cycling Road","Venice Beach Boardwalk","Venice","CRD03","2028-07-23",9,"Final","Men's Road Race","09:00","16:15",4.5,0,25),

    # Cycling Track - Carson Velodrome, Carson Zone
    ("Cycling Track","Carson Velodrome","Carson","CTR02","2028-07-25",11,"Final","Team Sprint Finals + Team Pursuit Qual","12:00","15:00",4.5,50,120),
    ("Cycling Track","Carson Velodrome","Carson","CTR05","2028-07-27",13,"Final","Omnium, Keirin, Sprint, Team Pursuit Finals","11:00","16:05",4.5,60,140),
    ("Cycling Track","Carson Velodrome","Carson","CTR09","2028-07-30",16,"Final","Sprint Finals, Keirin Finals, Omnium Finals","08:45","12:35",4.5,60,140),

    # Diving - Rose Bowl Aquatics Center, Pasadena Zone
    ("Diving","Rose Bowl Aquatics Center","Pasadena","DIV01","2028-07-16",2,"Preliminary","Women's 3m Springboard Preliminary","10:00","12:30",6.25,25,50),
    ("Diving","Rose Bowl Aquatics Center","Pasadena","DIV03","2028-07-17",3,"Final","Women's 3m Springboard Final","15:30","16:45",6.25,60,140),
    ("Diving","Rose Bowl Aquatics Center","Pasadena","DIV05","2028-07-18",4,"Semifinal","Men's 3m Springboard Semifinal","15:30","17:30",6.25,35,70),
    ("Diving","Rose Bowl Aquatics Center","Pasadena","DIV06","2028-07-19",5,"Final","Men's 3m Springboard Final","15:30","16:45",6.25,60,140),
    ("Diving","Rose Bowl Aquatics Center","Pasadena","DIV07","2028-07-20",6,"Preliminary","Women's 10m Platform Preliminary","10:00","12:30",6.25,25,50),
    ("Diving","Rose Bowl Aquatics Center","Pasadena","DIV10","2028-07-21",7,"Final","Women's 10m Platform Final","15:30","16:45",6.25,60,140),
    ("Diving","Rose Bowl Aquatics Center","Pasadena","DIV11","2028-07-22",8,"Semifinal","Men's 10m Platform Semifinal","10:00","12:00",6.25,30,60),
    ("Diving","Rose Bowl Aquatics Center","Pasadena","DIV12","2028-07-22",8,"Final","Men's 10m Platform Final","15:30","16:45",6.25,60,140),
    ("Diving","Rose Bowl Aquatics Center","Pasadena","DIV13","2028-07-25",11,"Final","Women's Synchro 3m Springboard Final","11:30","12:30",6.25,50,120),
    ("Diving","Rose Bowl Aquatics Center","Pasadena","DIV14","2028-07-26",12,"Final","Men's Synchro 3m Springboard Final","14:00","15:00",6.25,50,120),
    ("Diving","Rose Bowl Aquatics Center","Pasadena","DIV15","2028-07-27",13,"Final","Women's Synchro 10m Platform Final","14:00","15:00",6.25,50,120),
    ("Diving","Rose Bowl Aquatics Center","Pasadena","DIV16","2028-07-28",14,"Final","Men's Synchro 10m Platform Final","16:00","17:00",6.25,50,120),

    # Equestrian - Santa Anita Park, Arcadia Zone
    ("Equestrian","Santa Anita Park","Arcadia","EQU05","2028-07-18",4,"Final","Eventing Jumping Finals","16:30","22:00",4.5,40,100),
    ("Equestrian","Santa Anita Park","Arcadia","EQU12","2028-07-24",10,"Final","Dressage Freestyle Individual Final","08:30","12:00",4.5,40,100),
    ("Equestrian","Santa Anita Park","Arcadia","EQU16","2028-07-29",15,"Final","Jumping Individual Final","09:00","11:00",4.5,50,120),

    # Fencing - LA Convention Center Hall 1, DTLA Zone
    ("Fencing","LA Convention Center Hall 1","DTLA","FEN02","2028-07-15",1,"Final","Women's Epee + Men's Sabre Individual Gold","18:30","22:20",4.5,50,120),
    ("Fencing","LA Convention Center Hall 1","DTLA","FEN04","2028-07-16",2,"Final","Men's Epee + Women's Foil Individual Gold","18:30","22:40",4.5,50,120),
    ("Fencing","LA Convention Center Hall 1","DTLA","FEN06","2028-07-17",3,"Final","Women's Sabre + Men's Foil Individual Gold","18:30","22:40",4.5,50,120),

    # Flag Football - Exposition Park Stadium, Exposition Park Zone
    ("Flag Football","Exposition Park Stadium","Exposition Park","FFB01","2028-07-15",1,"Preliminary","Men's & Women's Prelims (3 Games)","14:00","17:15",4.5,25,50),
    ("Flag Football","Exposition Park Stadium","Exposition Park","FFB13","2028-07-21",7,"Final","Men's Bronze + Gold Medal Game","17:30","20:40",4.5,60,140),
    ("Flag Football","Exposition Park Stadium","Exposition Park","FFB14","2028-07-22",8,"Final","Women's Bronze + Gold Medal Game","12:30","15:40",4.5,60,140),

    # Golf - Riviera Country Club, Riviera Zone
    ("Golf","Riviera Country Club","Riviera","GLF04","2028-07-22",8,"Final","Men's Individual Stroke Play Round 4","09:00","18:30",4.5,40,100),
    ("Golf","Riviera Country Club","Riviera","GLF06","2028-07-24",10,"Final","Mixed Team Final Round","08:00","14:00",4.5,40,100),
    ("Golf","Riviera Country Club","Riviera","GLF10","2028-07-29",15,"Final","Women's Individual Stroke Play Round 4","09:00","18:30",4.5,40,100),

    # Handball - Long Beach Arena, Long Beach Zone
    ("Handball","Long Beach Arena","Long Beach","HBL07","2028-07-15",1,"Preliminary","Men's Preliminary Round (2 Matches)","09:00","12:30",4.5,25,50),
    ("Handball","Long Beach Arena","Long Beach","HBL44","2028-07-27",13,"Final","Men's Gold Medal Match","13:00","15:30",4.5,60,140),
    ("Handball","Long Beach Arena","Long Beach","HBL46","2028-07-28",14,"Final","Women's Gold Medal Match","13:00","15:30",4.5,60,140),

    # Hockey - Carson Field, Carson Zone
    ("Hockey","Carson Field","Carson","HOC01","2028-07-12",-2,"Preliminary","Men's Pool (2 Matches)","09:00","14:00",4.5,25,50),
    ("Hockey","Carson Field","Carson","HOC32","2028-07-28",14,"Final","Men's Gold Medal Match","21:00","23:30",4.5,60,140),
    ("Hockey","Carson Field","Carson","HOC34","2028-07-29",15,"Final","Women's Gold Medal Match","21:00","23:30",4.5,60,140),

    # Judo - LA Convention Center Hall 2, DTLA Zone
    ("Judo","LA Convention Center Hall 2","DTLA","JUD02","2028-07-15",1,"Final","Women's -48kg + Men's -60kg Finals","16:00","19:00",4.5,40,100),
    ("Judo","LA Convention Center Hall 2","DTLA","JUD16","2028-07-22",8,"Final","Mixed Team Final","16:00","19:00",4.5,50,120),

    # Lacrosse - Exposition Park Stadium, Exposition Park Zone
    ("Lacrosse","Exposition Park Stadium","Exposition Park","LAC11","2028-07-29",15,"Final","Men's Bronze + Gold Medal Game","13:30","16:15",4.5,50,120),
    ("Lacrosse","Exposition Park Stadium","Exposition Park","LAC12","2028-07-29",15,"Final","Women's Bronze + Gold Medal Game","20:30","23:15",4.5,50,120),

    # Modern Pentathlon - Valley Zone
    ("Modern Pentathlon","Valley Complex 2","Valley","MPN03","2028-07-17",3,"Final","Women's Individual Final","09:00","11:00",4.5,30,70),
    ("Modern Pentathlon","Valley Complex 2","Valley","MPN04","2028-07-18",4,"Final","Men's Individual Final","09:00","11:00",4.5,30,70),

    # Mountain Bike - City of Industry Zone
    ("Mountain Bike","Industry Hills MTB Course","City of Industry","MTB01","2028-07-17",3,"Final","Men's Cross-Country","11:00","13:30",4.5,25,50),
    ("Mountain Bike","Industry Hills MTB Course","City of Industry","MTB02","2028-07-18",4,"Final","Women's Cross-Country","11:00","13:30",4.5,25,50),

    # Open Water Swimming - Long Beach Zone
    ("Open Water Swimming","Belmont Shore","Long Beach","OWS01","2028-07-17",3,"Final","Women's 10km","13:30","16:30",4.5,0,25),
    ("Open Water Swimming","Belmont Shore","Long Beach","OWS02","2028-07-18",4,"Final","Men's 10km","13:30","16:30",4.5,0,25),

    # Rhythmic Gymnastics - Galen Center, Exposition Park Zone
    ("Rhythmic Gymnastics","Galen Center","Exposition Park","GRY01","2028-07-27",13,"Preliminary","Individual All-Around Qualification 1/2","12:30","15:45",5.5,30,60),
    ("Rhythmic Gymnastics","Galen Center","Exposition Park","GRY02","2028-07-27",13,"Preliminary","Individual All-Around Qualification 2/2","17:30","20:45",5.5,30,60),
    ("Rhythmic Gymnastics","Galen Center","Exposition Park","GRY03","2028-07-28",14,"Preliminary","Group All-Around Qualification","13:00","15:45",5.5,30,60),
    ("Rhythmic Gymnastics","Galen Center","Exposition Park","GRY04","2028-07-28",14,"Final","Individual All-Around Final","18:00","20:45",5.5,70,160),
    ("Rhythmic Gymnastics","Galen Center","Exposition Park","GRY05","2028-07-29",15,"Final","Group All-Around Final","13:00","14:45",5.5,50,120),

    # Rowing - Marine Stadium, Long Beach Zone
    ("Rowing","Marine Stadium","Long Beach","ROW03","2028-07-17",3,"Final","Multiple Rowing Finals","12:30","15:10",4.5,30,70),
    ("Rowing","Marine Stadium","Long Beach","ROW08","2028-07-22",8,"Final","Single Sculls + Eight Finals","10:30","11:50",4.5,30,70),

    # Rugby Sevens - Carson Stadium, Carson Zone
    ("Rugby Sevens","Carson Stadium","Carson","RU701","2028-07-12",-2,"Preliminary","Women's Pool Play (6 Matches)","10:00","13:00",6.0,25,50),
    ("Rugby Sevens","Carson Stadium","Carson","RU702","2028-07-12",-2,"Preliminary","Women's Pool Play (6 Matches)","16:00","19:00",6.0,25,50),
    ("Rugby Sevens","Carson Stadium","Carson","RU703","2028-07-13",-1,"Preliminary","Women's Pool Play (6 Matches)","10:00","13:00",6.0,25,50),
    ("Rugby Sevens","Carson Stadium","Carson","RU705","2028-07-15",1,"Semifinal","Women's Semifinal + Classifications","13:00","16:00",6.0,40,90),
    ("Rugby Sevens","Carson Stadium","Carson","RU706","2028-07-15",1,"Final","Women's Bronze + Gold Medal Match","19:00","21:30",6.0,60,140),
    ("Rugby Sevens","Carson Stadium","Carson","RU707","2028-07-16",2,"Preliminary","Men's Pool Play (6 Matches)","10:00","13:00",6.0,25,50),
    ("Rugby Sevens","Carson Stadium","Carson","RU708","2028-07-16",2,"Preliminary","Men's Pool Play (6 Matches)","16:00","19:00",6.0,25,50),
    ("Rugby Sevens","Carson Stadium","Carson","RU709","2028-07-17",3,"Preliminary","Men's Pool Play (6 Matches)","10:00","13:00",6.0,25,50),
    ("Rugby Sevens","Carson Stadium","Carson","RU710","2028-07-17",3,"Quarterfinal","Men's Quarterfinal (4 Matches)","16:00","19:00",6.0,35,70),
    ("Rugby Sevens","Carson Stadium","Carson","RU711","2028-07-18",4,"Semifinal","Men's Semifinal + Classifications","13:00","16:00",6.0,40,90),
    ("Rugby Sevens","Carson Stadium","Carson","RU712","2028-07-18",4,"Final","Men's Bronze + Gold Medal Match","19:00","21:30",6.0,60,140),

    # Sailing - various
    ("Sailing","Belmont Shore","Long Beach","SAL05","2028-07-20",6,"Final","Windsurfing Finals","14:00","17:00",4.5,25,50),

    # Shooting
    ("Shooting","Long Beach Target Shooting Hall","Long Beach","SHO01","2028-07-15",1,"Final","10m Air Rifle Finals","13:45","21:00",4.5,25,60),

    # Skateboarding - Valley Zone
    ("Skateboarding (Street)","Valley Complex 1","Valley","SKB03","2028-07-19",5,"Final","Women's Street Final","20:30","22:00",4.5,40,90),
    ("Skateboarding (Street)","Valley Complex 1","Valley","SKB04","2028-07-20",6,"Final","Men's Street Final","20:30","22:00",4.5,40,90),
    ("Skateboarding (Park)","Valley Complex 2","Valley","SKB07","2028-07-26",12,"Final","Men's Park Final","20:00","21:15",4.5,40,90),
    ("Skateboarding (Park)","Valley Complex 2","Valley","SKB08","2028-07-27",13,"Final","Women's Park Final","20:00","21:15",4.5,40,90),

    # Squash - Universal City Zone
    ("Squash","Comcast Squash Center","Universal City","SQU09","2028-07-23",9,"Final","Women's Bronze + Gold Match","20:30","23:30",4.5,50,120),
    ("Squash","Comcast Squash Center","Universal City","SQU10","2028-07-24",10,"Final","Men's Bronze + Gold Match","20:30","23:30",4.5,50,120),

    # Surfing - Trestles Beach Zone
    ("Surfing","Trestles State Beach","Trestles Beach","SRF04","2028-07-18",4,"Final","All Surfing Finals","07:00","17:30",4.5,30,70),

    # Swimming - 2028 Stadium, Inglewood Zone
    ("Swimming","2028 Stadium","Inglewood","SWM01","2028-07-22",8,"Preliminary","Heats: 100m Fly, 400m Free, 50m Fly, Backstroke, Breaststroke","09:30","11:30",6.5,30,60),
    ("Swimming","2028 Stadium","Inglewood","SWM02","2028-07-22",8,"Final","400m Free FINAL, 100m Fly SF, 4x100 Relay FINAL","18:00","20:00",6.5,100,225),
    ("Swimming","2028 Stadium","Inglewood","SWM03","2028-07-23",9,"Preliminary","Heats: Breaststroke, Backstroke, 100m Free, 400m IM","09:30","11:30",6.5,30,60),
    ("Swimming","2028 Stadium","Inglewood","SWM04","2028-07-23",9,"Final","100m Fly FINAL, 400m IM FINAL, Breaststroke FINAL","18:00","20:00",6.5,100,225),
    ("Swimming","2028 Stadium","Inglewood","SWM05","2028-07-24",10,"Preliminary","Heats: 200m Free, 100m Back, Breaststroke, 200m Fly, 1500m","09:30","11:30",6.5,30,60),
    ("Swimming","2028 Stadium","Inglewood","SWM06","2028-07-24",10,"Final","100m Free FINAL, 100m Back FINAL, 400m IM FINAL","18:00","20:00",6.5,100,225),
    ("Swimming","2028 Stadium","Inglewood","SWM07","2028-07-25",11,"Preliminary","Heats: 200m Free, 50m Free, 200m Breast, 1500m","09:30","11:30",6.5,30,60),
    ("Swimming","2028 Stadium","Inglewood","SWM08","2028-07-25",11,"Final","200m Free FINAL, 1500m FINAL, 200m Fly FINAL","18:00","20:00",6.5,100,225),
    ("Swimming","2028 Stadium","Inglewood","SWM09","2028-07-26",12,"Preliminary","Heats: 200m IM, 50m Fly, 200m Back","09:30","11:30",6.5,30,60),
    ("Swimming","2028 Stadium","Inglewood","SWM10","2028-07-26",12,"Final","50m Free FINAL, 4x200 Relay FINAL, 1500m FINAL","18:00","20:00",6.5,100,225),
    ("Swimming","2028 Stadium","Inglewood","SWM11","2028-07-27",13,"Preliminary","Heats: 200m IM, Breaststroke, 100m Free, Backstroke","09:30","11:30",6.5,30,60),
    ("Swimming","2028 Stadium","Inglewood","SWM12","2028-07-27",13,"Final","200m Back FINAL, 200m IM FINAL, 4x200 Relay FINAL","18:00","20:00",6.5,100,225),
    ("Swimming","2028 Stadium","Inglewood","SWM13","2028-07-28",14,"Preliminary","Heats: 100m Fly, 50m Back, 50m Breast, 800m, Mixed Medley Relay","09:30","11:30",6.5,30,60),
    ("Swimming","2028 Stadium","Inglewood","SWM14","2028-07-28",14,"Final","100m Fly SF, 200m Back FINAL, Breaststroke FINAL, 100m Free FINAL","18:00","20:00",6.5,100,225),
    ("Swimming","2028 Stadium","Inglewood","SWM15","2028-07-29",15,"Preliminary","Heats: 50m Free, 200m Fly, 800m, Relay heats","09:30","11:30",6.5,30,60),
    ("Swimming","2028 Stadium","Inglewood","SWM16","2028-07-29",15,"Final","100m Fly FINAL, 800m FINAL, Mixed Medley Relay FINAL","18:00","20:00",6.5,100,225),
    ("Swimming","2028 Stadium","Inglewood","SWM17","2028-07-30",16,"Final","50m Free FINAL, 200m Fly FINAL, 800m FINAL, Medley Relay FINALS","15:00","16:30",6.5,80,200),

    # Table Tennis - LA Convention Center Hall 3, DTLA Zone
    ("Table Tennis","LA Convention Center Hall 3","DTLA","TTE09","2028-07-17",3,"Final","Mixed Doubles Gold","21:00","23:15",4.5,40,100),
    ("Table Tennis","LA Convention Center Hall 3","DTLA","TTE23","2028-07-22",8,"Final","Women's Singles Gold","21:00","23:15",4.5,50,120),
    ("Table Tennis","LA Convention Center Hall 3","DTLA","TTE25","2028-07-23",9,"Final","Men's Singles Gold","21:00","23:15",4.5,50,120),
    ("Table Tennis","LA Convention Center Hall 3","DTLA","TTE37","2028-07-29",15,"Final","Mixed Team Gold","20:00","22:45",4.5,50,120),

    # Taekwondo - DTLA Zone
    ("Taekwondo","LA Convention Center Hall 1","DTLA","TKW03","2028-07-26",12,"Final","Women's -49kg + Men's -58kg Gold","19:30","23:00",4.5,40,100),
    ("Taekwondo","LA Convention Center Hall 1","DTLA","TKW06","2028-07-27",13,"Final","Men's -68kg + Women's -57kg Gold","19:30","23:00",4.5,40,100),

    # Tennis - Carson Zone
    ("Tennis","Carson Center Court","Carson","TEN10","2028-07-20",6,"Final","Mixed Doubles Gold","18:30","00:00",4.5,50,120),
    ("Tennis","Carson Center Court","Carson","TEN38","2028-07-27",13,"Final","Women's Singles Gold","11:00","16:30",4.5,60,150),
    ("Tennis","Carson Center Court","Carson","TEN40","2028-07-28",14,"Final","Men's Singles Gold","11:00","16:30",4.5,60,150),

    # Trampoline Gymnastics - DTLA Zone
    ("Trampoline Gymnastics","DTLA Arena","DTLA","GTR01","2028-07-21",7,"Final","Men's Qualification + Final","12:30","15:15",4.5,40,90),
    ("Trampoline Gymnastics","DTLA Arena","DTLA","GTR02","2028-07-21",7,"Final","Women's Qualification + Final","20:00","22:45",4.5,40,90),

    # Triathlon - Venice Zone
    ("Triathlon","Venice Beach","Venice","TRI01","2028-07-15",1,"Final","Women's Individual","07:30","10:10",4.5,0,25),
    ("Triathlon","Venice Beach","Venice","TRI02","2028-07-16",2,"Final","Men's Individual","07:30","10:00",4.5,0,25),
    ("Triathlon","Venice Beach","Venice","TRI03","2028-07-20",6,"Final","Mixed Relay","08:00","10:00",4.5,0,25),

    # Volleyball - Honda Center, Anaheim Zone
    ("Volleyball","Honda Center","Anaheim","VVO01","2028-07-15",1,"Preliminary","Men's Preliminary","09:00","11:30",8.0,25,50),
    ("Volleyball","Honda Center","Anaheim","VVO02","2028-07-15",1,"Preliminary","Men's Preliminary","13:00","15:30",8.0,25,50),
    ("Volleyball","Honda Center","Anaheim","VVO03","2028-07-15",1,"Preliminary","Men's Preliminary","17:00","19:30",8.0,25,50),
    ("Volleyball","Honda Center","Anaheim","VVO04","2028-07-15",1,"Preliminary","Men's Preliminary","21:00","23:30",8.0,25,50),
    ("Volleyball","Honda Center","Anaheim","VVO07","2028-07-16",2,"Preliminary","Women's Preliminary","17:00","19:30",8.0,25,50),
    ("Volleyball","Honda Center","Anaheim","VVO08","2028-07-16",2,"Preliminary","Women's Preliminary","21:00","23:30",8.0,25,50),
    ("Volleyball","Honda Center","Anaheim","VVO09","2028-07-17",3,"Preliminary","Women's Preliminary","09:00","11:30",8.0,25,50),
    ("Volleyball","Honda Center","Anaheim","VVO13","2028-07-18",4,"Preliminary","Men's Preliminary","09:00","11:30",8.0,25,50),
    ("Volleyball","Honda Center","Anaheim","VVO17","2028-07-19",5,"Preliminary","Men's Preliminary","09:00","11:30",8.0,25,50),
    ("Volleyball","Honda Center","Anaheim","VVO21","2028-07-20",6,"Preliminary","Women's Preliminary","09:00","11:30",8.0,25,50),
    ("Volleyball","Honda Center","Anaheim","VVO25","2028-07-21",7,"Preliminary","Men's Preliminary","09:00","11:30",8.0,25,50),
    ("Volleyball","Honda Center","Anaheim","VVO29","2028-07-22",8,"Preliminary","Men's Preliminary","09:00","11:30",8.0,25,50),
    ("Volleyball","Honda Center","Anaheim","VVO33","2028-07-23",9,"Preliminary","Women's Preliminary","09:00","11:30",8.0,25,50),
    ("Volleyball","Honda Center","Anaheim","VVO37","2028-07-24",10,"Quarterfinal","Men's Quarterfinal","09:00","11:30",8.0,50,110),
    ("Volleyball","Honda Center","Anaheim","VVO39","2028-07-24",10,"Quarterfinal","Men's Quarterfinal","17:00","19:30",8.0,50,110),
    ("Volleyball","Honda Center","Anaheim","VVO41","2028-07-25",11,"Quarterfinal","Women's Quarterfinal","09:00","11:30",8.0,50,110),
    ("Volleyball","Honda Center","Anaheim","VVO43","2028-07-25",11,"Quarterfinal","Women's Quarterfinal","17:00","19:30",8.0,50,110),
    ("Volleyball","Honda Center","Anaheim","VVO45","2028-07-26",12,"Semifinal","Men's Semifinal","11:00","13:30",8.0,70,150),
    ("Volleyball","Honda Center","Anaheim","VVO46","2028-07-26",12,"Semifinal","Men's Semifinal","16:00","18:30",8.0,70,150),
    ("Volleyball","Honda Center","Anaheim","VVO47","2028-07-27",13,"Semifinal","Women's Semifinal","11:00","13:30",8.0,70,150),
    ("Volleyball","Honda Center","Anaheim","VVO48","2028-07-27",13,"Semifinal","Women's Semifinal","16:00","18:30",8.0,70,150),
    ("Volleyball","Honda Center","Anaheim","VVO49","2028-07-28",14,"Bronze","Men's Bronze Medal Match","20:30","23:00",8.0,60,130),
    ("Volleyball","Honda Center","Anaheim","VVO50","2028-07-29",15,"Final","Men's Gold Medal Match","10:00","13:15",8.0,120,275),
    ("Volleyball","Honda Center","Anaheim","VVO51","2028-07-29",15,"Bronze","Women's Bronze Medal Match","14:45","17:15",8.0,60,130),
    ("Volleyball","Honda Center","Anaheim","VVO52","2028-07-30",16,"Final","Women's Gold Medal Match","10:00","13:15",8.0,120,275),

    # Water Polo - Long Beach Aquatics Center, Long Beach Zone
    ("Water Polo","Long Beach Aquatics Center","Long Beach","WPO07","2028-07-15",1,"Preliminary","Men's Preliminary (2 Matches)","10:00","13:00",4.5,25,50),
    ("Water Polo","Long Beach Aquatics Center","Long Beach","WPO26","2028-07-22",8,"Final","Men's Gold Medal Match","15:00","17:00",4.5,50,120),
    ("Water Polo","Long Beach Aquatics Center","Long Beach","WPO28","2028-07-23",9,"Final","Women's Gold Medal Match","15:00","17:00",4.5,50,120),

    # Weightlifting - Peacock Theater, DTLA Zone
    ("Weightlifting","Peacock Theater","DTLA","WLF01","2028-07-25",11,"Final","Men's 65kg","16:50","19:00",4.5,35,80),
    ("Weightlifting","Peacock Theater","DTLA","WLF10","2028-07-29",15,"Final","Women's +86kg","20:50","23:00",4.5,35,80),

    # Wrestling - DTLA Zone
    ("Wrestling","LA Convention Center Hall 2","DTLA","WRE04","2028-07-25",11,"Final","Greco-Roman 60kg/130kg + Freestyle 50kg Gold","19:00","22:45",4.5,40,100),
    ("Wrestling","LA Convention Center Hall 2","DTLA","WRE13","2028-07-30",16,"Final","Freestyle 65kg/97kg/76kg Gold","11:00","14:30",4.5,40,100),

    # Artistic Swimming - Long Beach Zone
    ("Artistic Swimming","Long Beach Aquatics Center","Long Beach","SWA02","2028-07-26",12,"Final","Women's Duet Free","11:00","13:15",4.5,40,90),
    ("Artistic Swimming","Long Beach Aquatics Center","Long Beach","SWA05","2028-07-29",15,"Final","Open Team Acrobatic","10:45","12:30",4.5,40,90),

    # Canoe Sprint - Marine Stadium, Long Beach Zone
    ("Canoe Sprint","Marine Stadium","Long Beach","CSP02","2028-07-26",12,"Final","Kayak Double + Canoe Single Finals","09:00","12:40",4.5,30,70),
    ("Canoe Sprint","Marine Stadium","Long Beach","CSP05","2028-07-29",15,"Final","Canoe Single + Kayak Four Finals","09:00","12:55",4.5,30,70),

    # Rowing Coastal Beach Sprints
    ("Rowing Beach Sprints","Belmont Shore","Long Beach","RCB02","2028-07-24",10,"Final","Solo Final 8","14:30","16:50",4.5,25,50),

    # Football (Soccer) - Final stages
    ("Football (Soccer)","Rose Bowl Stadium","Pasadena","FBL57","2028-07-28",14,"Final","Men's Gold Medal Match","18:00","21:00",4.5,80,200),
    ("Football (Soccer)","Rose Bowl Stadium","Pasadena","FBL58","2028-07-29",15,"Final","Women's Gold Medal Match","12:30","15:30",4.5,80,200),
]

# Write CSV
with open('/home/claude/la28_shiny_app/sessions_data.csv', 'w', newline='') as f:
    writer = csv.writer(f)
    writer.writerow(['sport','venue','zone','session_code','date','games_day','session_type','description','start_time','end_time','default_excitement','est_cost_low','est_cost_high'])
    for s in sessions:
        writer.writerow(s)

print(f"Wrote {len(sessions)} sessions to CSV")

# Also create zone distance matrix (approximate drive times in minutes)
zones = ["DTLA","Exposition Park","Inglewood","Carson","Long Beach","Anaheim","Pasadena","Valley","Riviera","Universal City","Venice","Arcadia","Pomona","City of Industry","Trestles Beach","Whittier Narrows","OKC","TBD"]
# Simplified: same-zone = 0, adjacent = 15-25, far = 30-60
distances = {}
for z in zones:
    distances[z] = {}
    for z2 in zones:
        if z == z2:
            distances[z][z2] = 0
        else:
            distances[z][z2] = 45  # default

# Override with approximate LA drive times
close_pairs = [
    ("DTLA","Exposition Park",10), ("DTLA","Valley",20), ("DTLA","Universal City",20),
    ("DTLA","Pasadena",25), ("Exposition Park","Inglewood",20), ("Exposition Park","Venice",20),
    ("Inglewood","Carson",15), ("Carson","Long Beach",15), ("Inglewood","Long Beach",25),
    ("Long Beach","Anaheim",25), ("Carson","Anaheim",30), ("Pasadena","Arcadia",15),
    ("DTLA","Inglewood",20), ("DTLA","Carson",25), ("DTLA","Long Beach",35),
    ("DTLA","Anaheim",45), ("Exposition Park","Carson",20), ("Exposition Park","Long Beach",30),
    ("Exposition Park","Pasadena",25), ("Inglewood","Anaheim",35), ("Valley","Universal City",10),
    ("Valley","Pasadena",30), ("Arcadia","City of Industry",20), ("Pomona","City of Industry",15),
    ("Riviera","Venice",15), ("Riviera","Exposition Park",20), ("Riviera","DTLA",25),
    ("Carson","Exposition Park",20), ("Long Beach","Exposition Park",30),
]
for z1, z2, d in close_pairs:
    if z1 in distances and z2 in distances[z1]:
        distances[z1][z2] = d
        distances[z2][z1] = d

with open('/home/claude/la28_shiny_app/zone_distances.csv', 'w', newline='') as f:
    writer = csv.writer(f)
    writer.writerow(['from_zone','to_zone','drive_minutes'])
    for z1 in zones:
        for z2 in zones:
            writer.writerow([z1, z2, distances[z1][z2]])

print(f"Wrote zone distance matrix ({len(zones)} zones)")
