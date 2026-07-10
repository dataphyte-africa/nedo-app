import '../models/location_option.dart';

const states = ['Abia', 'Osun', 'Lagos', 'Oyo', 'Rivers', 'Kano'];

const stateIds = {
  'Abia': 29,
  'Osun': 31,
  'Lagos': 1,
  'Oyo': 2,
  'Rivers': 3,
  'Kano': 4,
};

const lgasByState = {
  'Abia': ['Aba North', 'Aba South', 'Umuahia North'],
  'Osun': ['Ede North', 'Ede South', 'Osogbo'],
  'Lagos': ['Ikeja', 'Surulere', 'Eti-Osa'],
  'Oyo': ['Ibadan North', 'Ibadan South-West', 'Ogbomosho North'],
  'Rivers': ['Port Harcourt', 'Obio-Akpor', 'Bonny'],
  'Kano': ['Nasarawa', 'Fagge', 'Dala'],
};

const lgaIds = {
  'Aba North': 599,
  'Aba South': 600,
  'Umuahia North': 601,
  'Ede North': 657,
  'Ede South': 658,
  'Osogbo': 659,
  'Ikeja': 2,
  'Surulere': 3,
  'Eti-Osa': 4,
  'Ibadan North': 5,
  'Ibadan South-West': 6,
  'Ogbomosho North': 7,
  'Port Harcourt': 8,
  'Obio-Akpor': 9,
  'Bonny': 10,
  'Nasarawa': 11,
  'Fagge': 12,
  'Dala': 13,
};

const registrationAreasByLga = {
  'Aba North': ['Osusu I', 'Osusu II', 'Ariaria Market'],
  'Aba South': ['Asa', 'Eziukwu', 'Ngwa Road'],
  'Umuahia North': ['Ibeku East', 'Ibeku West', 'Urban Ward I'],
  'Ede North': ['Sabo/Agbongbe I', 'Oke Gada', 'Bara Ejemu'],
  'Ede South': ['Babansale', 'Alajue I', 'Oloki Akoda'],
  'Osogbo': ['Ataoja A', 'Ataoja B', 'Oke Baale'],
  'Ikeja': ['Alausa', 'Oregun', 'Allen'],
  'Surulere': ['Aguda', 'Ijesha', 'Coker'],
  'Eti-Osa': ['Ikoyi', 'Victoria Island', 'Lekki'],
  'Ibadan North': ['Bodija', 'Sango', 'Agbowo'],
  'Ibadan South-West': ['Ring Road', 'Challenge', 'Oke-Ado'],
  'Ogbomosho North': ['Sabo', 'Isale Ora', 'Aguodo'],
  'Port Harcourt': ['Mile 1', 'Mile 3', 'Borokiri'],
  'Obio-Akpor': ['Rumuokoro', 'Rumuigbo', 'Choba'],
  'Bonny': ['Finima', 'Abalamabie', 'Oloma'],
  'Nasarawa': ['Giginyu', 'Hotoro', 'Tudun Wada'],
  'Fagge': ['Sabon Gari', 'Fagge A', 'Kwakwaci'],
  'Dala': ['Gwammaja', 'Kofar Ruwa', 'Gobirawa'],
};

const registrationAreaIds = {
  'Osusu I': 3,
  'Osusu II': 4,
  'Ariaria Market': 5,
  'Asa': 6,
  'Eziukwu': 7,
  'Ngwa Road': 8,
  'Ibeku East': 9,
  'Ibeku West': 10,
  'Urban Ward I': 11,
  'Sabo/Agbongbe I': 6833,
  'Oke Gada': 6834,
  'Bara Ejumu': 6835,
  'Bara Ejemu': 6835,
  'Babansale': 6836,
  'Alajue I': 6837,
  'Oloki Akoda': 6838,
  'Ataoja A': 6839,
  'Ataoja B': 6840,
  'Oke Baale': 6841,
  'Alausa': 12,
  'Oregun': 13,
  'Allen': 14,
  'Aguda': 15,
  'Ijesha': 16,
  'Coker': 17,
  'Ikoyi': 18,
  'Victoria Island': 19,
  'Lekki': 20,
  'Bodija': 21,
  'Sango': 22,
  'Agbowo': 23,
  'Ring Road': 24,
  'Challenge': 25,
  'Oke-Ado': 26,
  'Sabo': 27,
  'Isale Ora': 28,
  'Aguodo': 29,
  'Mile 1': 30,
  'Mile 3': 31,
  'Borokiri': 32,
  'Rumuokoro': 33,
  'Rumuigbo': 34,
  'Choba': 35,
  'Finima': 36,
  'Abalamabie': 37,
  'Oloma': 38,
  'Giginyu': 39,
  'Hotoro': 40,
  'Tudun Wada': 41,
  'Sabon Gari': 42,
  'Fagge A': 43,
  'Kwakwaci': 44,
  'Gwammaja': 45,
  'Kofar Ruwa': 46,
  'Gobirawa': 47,
};

final mockStates = [
  for (final entry in stateIds.entries)
    LocationOption(id: entry.value, name: entry.key),
];

final mockLgasByStateId = {
  for (final stateEntry in stateIds.entries)
    stateEntry.value: [
      for (final lgaName in lgasByState[stateEntry.key] ?? const <String>[])
        LocationOption(id: lgaIds[lgaName] ?? 0, name: lgaName),
    ],
};

final mockRegistrationAreasByLgaId = {
  for (final lgaEntry in lgaIds.entries)
    lgaEntry.value: [
      for (final areaName
          in registrationAreasByLga[lgaEntry.key] ?? const <String>[])
        LocationOption(id: registrationAreaIds[areaName] ?? 0, name: areaName),
    ],
};

const elections = [
  '2027 Presidential Election',
  '2027 Governorship Election',
  'Senate Bye Election',
];

const pollingUnits = [
  'PU 001 - Community Primary School',
  'PU 012 - Town Hall',
  'PU 047 - Market Square',
];

const incidentCategories = [
  'Violence',
  'Vote buying',
  'Ballot box snatching',
  'BVAS malfunction',
  'Intimidation',
  'Logistics delay',
];
