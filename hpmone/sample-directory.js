// SAMPLE directory for the demo. Made-up people. Replace with HPM's real directory (Directory → Import CSV).
// Generated; the same data is in supabase/hpmone-seed.sql.
window.HPM_SAMPLE = {
"departments": [
{
"id": "EXE",
"name": "Executive",
"icon": "🏛️"
},
{
"id": "OPS",
"name": "Cleaning Operations",
"icon": "🧹"
},
{
"id": "FLT",
"name": "Fleet",
"icon": "🚐"
},
{
"id": "ENG",
"name": "Engineering",
"icon": "🏗️"
},
{
"id": "ADM",
"name": "Admin & HR",
"icon": "🗂️"
},
{
"id": "FIN",
"name": "Finance",
"icon": "💵"
}
],
"positions": [
{
"name": "Director",
"level": 5,
"department": "EXE",
"perms": [
"director"
]
},
{
"name": "Operations Manager",
"level": 4,
"department": "OPS",
"perms": []
},
{
"name": "Fleet Manager",
"level": 4,
"department": "FLT",
"perms": []
},
{
"name": "Engineering Manager",
"level": 4,
"department": "ENG",
"perms": []
},
{
"name": "Admin & HR Manager",
"level": 4,
"department": "ADM",
"perms": [
"hr"
]
},
{
"name": "Finance Manager",
"level": 4,
"department": "FIN",
"perms": []
},
{
"name": "Site Supervisor",
"level": 3,
"department": "OPS",
"perms": []
},
{
"name": "Dispatcher",
"level": 3,
"department": "FLT",
"perms": [
"dispatcher"
]
},
{
"name": "Lead Engineer",
"level": 3,
"department": "ENG",
"perms": []
},
{
"name": "HR Officer",
"level": 3,
"department": "ADM",
"perms": [
"hr"
]
},
{
"name": "Chief Accountant",
"level": 3,
"department": "FIN",
"perms": []
},
{
"name": "Team Leader",
"level": 2,
"department": "OPS",
"perms": []
},
{
"name": "Senior Technician",
"level": 2,
"department": "ENG",
"perms": []
},
{
"name": "Engineer",
"level": 1,
"department": "ENG",
"perms": []
},
{
"name": "Draftsman",
"level": 1,
"department": "ENG",
"perms": []
},
{
"name": "Admin Officer",
"level": 1,
"department": "ADM",
"perms": []
},
{
"name": "Accountant",
"level": 1,
"department": "FIN",
"perms": []
},
{
"name": "Cleaner",
"level": 0,
"department": "OPS",
"perms": []
},
{
"name": "Driver",
"level": 0,
"department": "FLT",
"perms": []
},
{
"name": "Guard",
"level": 0,
"department": "ADM",
"perms": []
}
],
"kinds": [
{
"kind": "leave",
"label": "Leave",
"icon": "🏖️",
"unit": "days",
"approver_perm": null
},
{
"kind": "purchase",
"label": "Purchase",
"icon": "🧴",
"unit": "USD",
"approver_perm": null
},
{
"kind": "vehicle",
"label": "Vehicle",
"icon": "🚐",
"unit": "trip",
"approver_perm": "dispatcher"
},
{
"kind": "overtime",
"label": "Overtime",
"icon": "⏱️",
"unit": "hours",
"approver_perm": null
},
{
"kind": "advance",
"label": "Cash advance",
"icon": "💵",
"unit": "USD",
"approver_perm": null
}
],
"limits": [
{
"kind": "leave",
"level": 3,
"max": 2
},
{
"kind": "leave",
"level": 4,
"max": 10
},
{
"kind": "leave",
"level": 5,
"max": null
},
{
"kind": "purchase",
"level": 3,
"max": 200
},
{
"kind": "purchase",
"level": 4,
"max": 2000
},
{
"kind": "purchase",
"level": 5,
"max": null
},
{
"kind": "overtime",
"level": 3,
"max": 8
},
{
"kind": "overtime",
"level": 4,
"max": 40
},
{
"kind": "overtime",
"level": 5,
"max": null
},
{
"kind": "advance",
"level": 4,
"max": 500
},
{
"kind": "advance",
"level": 5,
"max": null
}
],
"settings": {
"escalation": {
"steps_min": [
0,
15,
45
],
"max_level": 4
}
},
"people": [
{
"id": "HPM001",
"name": "Sok Dara",
"position": "Director",
"department": "EXE",
"site": "HQ",
"reports_to": null,
"phone": "",
"email": ""
},
{
"id": "HPM010",
"name": "Pich Leakhena",
"position": "Operations Manager",
"department": "OPS",
"site": "HQ",
"reports_to": "HPM001",
"phone": "",
"email": ""
},
{
"id": "HPM011",
"name": "Yim Kimly",
"position": "Fleet Manager",
"department": "FLT",
"site": "HQ",
"reports_to": "HPM001",
"phone": "",
"email": ""
},
{
"id": "HPM012",
"name": "Chan Veasna",
"position": "Engineering Manager",
"department": "ENG",
"site": "HQ",
"reports_to": "HPM001",
"phone": "",
"email": ""
},
{
"id": "HPM013",
"name": "Ros Makara",
"position": "Admin & HR Manager",
"department": "ADM",
"site": "HQ",
"reports_to": "HPM001",
"phone": "",
"email": ""
},
{
"id": "HPM014",
"name": "Chea Sreyleak",
"position": "Finance Manager",
"department": "FIN",
"site": "HQ",
"reports_to": "HPM001",
"phone": "",
"email": ""
},
{
"id": "HPM101",
"name": "Keo Rany",
"position": "Site Supervisor",
"department": "OPS",
"site": "HQ",
"reports_to": "HPM010",
"phone": "",
"email": ""
},
{
"id": "HPM102",
"name": "Sam Kosal",
"position": "Site Supervisor",
"department": "OPS",
"site": "TB",
"reports_to": "HPM010",
"phone": "",
"email": ""
},
{
"id": "HPM103",
"name": "Hun Visal",
"position": "Site Supervisor",
"department": "OPS",
"site": "CL",
"reports_to": "HPM010",
"phone": "",
"email": ""
},
{
"id": "HPM104",
"name": "Lim Sreynich",
"position": "Site Supervisor",
"department": "OPS",
"site": "GH",
"reports_to": "HPM010",
"phone": "",
"email": ""
},
{
"id": "HPM201",
"name": "Seng Bopha",
"position": "Team Leader",
"department": "OPS",
"site": "HQ",
"reports_to": "HPM101",
"phone": "",
"email": ""
},
{
"id": "HPM501",
"name": "Kim Malis",
"position": "Cleaner",
"department": "OPS",
"site": "HQ",
"reports_to": "HPM201",
"phone": "",
"email": ""
},
{
"id": "HPM502",
"name": "Heng Bunna",
"position": "Cleaner",
"department": "OPS",
"site": "HQ",
"reports_to": "HPM201",
"phone": "",
"email": ""
},
{
"id": "HPM503",
"name": "Tep Rithy",
"position": "Cleaner",
"department": "OPS",
"site": "HQ",
"reports_to": "HPM201",
"phone": "",
"email": ""
},
{
"id": "HPM504",
"name": "Long Narin",
"position": "Cleaner",
"department": "OPS",
"site": "HQ",
"reports_to": "HPM201",
"phone": "",
"email": ""
},
{
"id": "HPM202",
"name": "Meas Vibol",
"position": "Team Leader",
"department": "OPS",
"site": "TA",
"reports_to": "HPM101",
"phone": "",
"email": ""
},
{
"id": "HPM505",
"name": "Ung Sophea",
"position": "Cleaner",
"department": "OPS",
"site": "TA",
"reports_to": "HPM202",
"phone": "",
"email": ""
},
{
"id": "HPM506",
"name": "Nhem Chenda",
"position": "Cleaner",
"department": "OPS",
"site": "TA",
"reports_to": "HPM202",
"phone": "",
"email": ""
},
{
"id": "HPM507",
"name": "Ouk Samnang",
"position": "Cleaner",
"department": "OPS",
"site": "TA",
"reports_to": "HPM202",
"phone": "",
"email": ""
},
{
"id": "HPM508",
"name": "Vann Nimol",
"position": "Cleaner",
"department": "OPS",
"site": "TA",
"reports_to": "HPM202",
"phone": "",
"email": ""
},
{
"id": "HPM203",
"name": "Sok Vuthy",
"position": "Team Leader",
"department": "OPS",
"site": "TB",
"reports_to": "HPM102",
"phone": "",
"email": ""
},
{
"id": "HPM509",
"name": "Pich Rachana",
"position": "Cleaner",
"department": "OPS",
"site": "TB",
"reports_to": "HPM203",
"phone": "",
"email": ""
},
{
"id": "HPM510",
"name": "Yim Sopheap",
"position": "Cleaner",
"department": "OPS",
"site": "TB",
"reports_to": "HPM203",
"phone": "",
"email": ""
},
{
"id": "HPM511",
"name": "Chan Sothea",
"position": "Cleaner",
"department": "OPS",
"site": "TB",
"reports_to": "HPM203",
"phone": "",
"email": ""
},
{
"id": "HPM512",
"name": "Ros Piseth",
"position": "Cleaner",
"department": "OPS",
"site": "TB",
"reports_to": "HPM203",
"phone": "",
"email": ""
},
{
"id": "HPM204",
"name": "Chea Phalla",
"position": "Team Leader",
"department": "OPS",
"site": "CN",
"reports_to": "HPM102",
"phone": "",
"email": ""
},
{
"id": "HPM513",
"name": "Keo Pisey",
"position": "Cleaner",
"department": "OPS",
"site": "CN",
"reports_to": "HPM204",
"phone": "",
"email": ""
},
{
"id": "HPM514",
"name": "Sam Kanha",
"position": "Cleaner",
"department": "OPS",
"site": "CN",
"reports_to": "HPM204",
"phone": "",
"email": ""
},
{
"id": "HPM515",
"name": "Hun Davy",
"position": "Cleaner",
"department": "OPS",
"site": "CN",
"reports_to": "HPM204",
"phone": "",
"email": ""
},
{
"id": "HPM516",
"name": "Lim Sreymom",
"position": "Cleaner",
"department": "OPS",
"site": "CN",
"reports_to": "HPM204",
"phone": "",
"email": ""
},
{
"id": "HPM205",
"name": "Seng Sokha",
"position": "Team Leader",
"department": "OPS",
"site": "CL",
"reports_to": "HPM103",
"phone": "",
"email": ""
},
{
"id": "HPM517",
"name": "Kim Chantha",
"position": "Cleaner",
"department": "OPS",
"site": "CL",
"reports_to": "HPM205",
"phone": "",
"email": ""
},
{
"id": "HPM518",
"name": "Heng Vanna",
"position": "Cleaner",
"department": "OPS",
"site": "CL",
"reports_to": "HPM205",
"phone": "",
"email": ""
},
{
"id": "HPM519",
"name": "Tep Rotha",
"position": "Cleaner",
"department": "OPS",
"site": "CL",
"reports_to": "HPM205",
"phone": "",
"email": ""
},
{
"id": "HPM520",
"name": "Long Thida",
"position": "Cleaner",
"department": "OPS",
"site": "CL",
"reports_to": "HPM205",
"phone": "",
"email": ""
},
{
"id": "HPM206",
"name": "Meas Dara",
"position": "Team Leader",
"department": "OPS",
"site": "WH",
"reports_to": "HPM103",
"phone": "",
"email": ""
},
{
"id": "HPM521",
"name": "Ung Leakhena",
"position": "Cleaner",
"department": "OPS",
"site": "WH",
"reports_to": "HPM206",
"phone": "",
"email": ""
},
{
"id": "HPM522",
"name": "Nhem Kimly",
"position": "Cleaner",
"department": "OPS",
"site": "WH",
"reports_to": "HPM206",
"phone": "",
"email": ""
},
{
"id": "HPM523",
"name": "Ouk Veasna",
"position": "Cleaner",
"department": "OPS",
"site": "WH",
"reports_to": "HPM206",
"phone": "",
"email": ""
},
{
"id": "HPM524",
"name": "Vann Makara",
"position": "Cleaner",
"department": "OPS",
"site": "WH",
"reports_to": "HPM206",
"phone": "",
"email": ""
},
{
"id": "HPM207",
"name": "Sok Sreyleak",
"position": "Team Leader",
"department": "OPS",
"site": "GH",
"reports_to": "HPM104",
"phone": "",
"email": ""
},
{
"id": "HPM525",
"name": "Pich Rany",
"position": "Cleaner",
"department": "OPS",
"site": "GH",
"reports_to": "HPM207",
"phone": "",
"email": ""
},
{
"id": "HPM526",
"name": "Yim Kosal",
"position": "Cleaner",
"department": "OPS",
"site": "GH",
"reports_to": "HPM207",
"phone": "",
"email": ""
},
{
"id": "HPM527",
"name": "Chan Visal",
"position": "Cleaner",
"department": "OPS",
"site": "GH",
"reports_to": "HPM207",
"phone": "",
"email": ""
},
{
"id": "HPM528",
"name": "Ros Sreynich",
"position": "Cleaner",
"department": "OPS",
"site": "GH",
"reports_to": "HPM207",
"phone": "",
"email": ""
},
{
"id": "HPM208",
"name": "Chea Bopha",
"position": "Team Leader",
"department": "OPS",
"site": "CP",
"reports_to": "HPM104",
"phone": "",
"email": ""
},
{
"id": "HPM529",
"name": "Keo Malis",
"position": "Cleaner",
"department": "OPS",
"site": "CP",
"reports_to": "HPM208",
"phone": "",
"email": ""
},
{
"id": "HPM530",
"name": "Sam Bunna",
"position": "Cleaner",
"department": "OPS",
"site": "CP",
"reports_to": "HPM208",
"phone": "",
"email": ""
},
{
"id": "HPM531",
"name": "Hun Rithy",
"position": "Cleaner",
"department": "OPS",
"site": "CP",
"reports_to": "HPM208",
"phone": "",
"email": ""
},
{
"id": "HPM532",
"name": "Lim Narin",
"position": "Cleaner",
"department": "OPS",
"site": "CP",
"reports_to": "HPM208",
"phone": "",
"email": ""
},
{
"id": "HPM111",
"name": "Seng Vibol",
"position": "Dispatcher",
"department": "FLT",
"site": "HQ",
"reports_to": "HPM011",
"phone": "",
"email": ""
},
{
"id": "HPM601",
"name": "Kim Sophea",
"position": "Driver",
"department": "FLT",
"site": "CP",
"reports_to": "HPM111",
"phone": "",
"email": ""
},
{
"id": "HPM602",
"name": "Heng Chenda",
"position": "Driver",
"department": "FLT",
"site": "CP",
"reports_to": "HPM111",
"phone": "",
"email": ""
},
{
"id": "HPM603",
"name": "Tep Samnang",
"position": "Driver",
"department": "FLT",
"site": "CP",
"reports_to": "HPM111",
"phone": "",
"email": ""
},
{
"id": "HPM604",
"name": "Long Nimol",
"position": "Driver",
"department": "FLT",
"site": "CP",
"reports_to": "HPM111",
"phone": "",
"email": ""
},
{
"id": "HPM605",
"name": "Meas Vuthy",
"position": "Driver",
"department": "FLT",
"site": "CP",
"reports_to": "HPM111",
"phone": "",
"email": ""
},
{
"id": "HPM606",
"name": "Ung Rachana",
"position": "Driver",
"department": "FLT",
"site": "CP",
"reports_to": "HPM111",
"phone": "",
"email": ""
},
{
"id": "HPM121",
"name": "Nhem Sopheap",
"position": "Lead Engineer",
"department": "ENG",
"site": "HQ",
"reports_to": "HPM012",
"phone": "",
"email": ""
},
{
"id": "HPM122",
"name": "Ouk Sothea",
"position": "Senior Technician",
"department": "ENG",
"site": "HQ",
"reports_to": "HPM121",
"phone": "",
"email": ""
},
{
"id": "HPM401",
"name": "Vann Piseth",
"position": "Engineer",
"department": "ENG",
"site": "HQ",
"reports_to": "HPM121",
"phone": "",
"email": ""
},
{
"id": "HPM402",
"name": "Sok Phalla",
"position": "Engineer",
"department": "ENG",
"site": "HQ",
"reports_to": "HPM121",
"phone": "",
"email": ""
},
{
"id": "HPM403",
"name": "Pich Pisey",
"position": "Engineer",
"department": "ENG",
"site": "HQ",
"reports_to": "HPM121",
"phone": "",
"email": ""
},
{
"id": "HPM404",
"name": "Yim Kanha",
"position": "Draftsman",
"department": "ENG",
"site": "HQ",
"reports_to": "HPM122",
"phone": "",
"email": ""
},
{
"id": "HPM405",
"name": "Chan Davy",
"position": "Draftsman",
"department": "ENG",
"site": "HQ",
"reports_to": "HPM122",
"phone": "",
"email": ""
},
{
"id": "HPM131",
"name": "Ros Sreymom",
"position": "HR Officer",
"department": "ADM",
"site": "HQ",
"reports_to": "HPM013",
"phone": "",
"email": ""
},
{
"id": "HPM301",
"name": "Chea Sokha",
"position": "Admin Officer",
"department": "ADM",
"site": "HQ",
"reports_to": "HPM131",
"phone": "",
"email": ""
},
{
"id": "HPM302",
"name": "Keo Chantha",
"position": "Admin Officer",
"department": "ADM",
"site": "HQ",
"reports_to": "HPM131",
"phone": "",
"email": ""
},
{
"id": "HPM701",
"name": "Sam Vanna",
"position": "Guard",
"department": "ADM",
"site": "HQ",
"reports_to": "HPM131",
"phone": "",
"email": ""
},
{
"id": "HPM702",
"name": "Hun Rotha",
"position": "Guard",
"department": "ADM",
"site": "WH",
"reports_to": "HPM131",
"phone": "",
"email": ""
},
{
"id": "HPM141",
"name": "Lim Thida",
"position": "Chief Accountant",
"department": "FIN",
"site": "HQ",
"reports_to": "HPM014",
"phone": "",
"email": ""
},
{
"id": "HPM311",
"name": "Seng Dara",
"position": "Accountant",
"department": "FIN",
"site": "HQ",
"reports_to": "HPM141",
"phone": "",
"email": ""
},
{
"id": "HPM312",
"name": "Kim Leakhena",
"position": "Accountant",
"department": "FIN",
"site": "HQ",
"reports_to": "HPM141",
"phone": "",
"email": ""
}
]
};
