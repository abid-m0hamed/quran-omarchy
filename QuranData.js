.pragma library

var DEFAULT_BASE_URL = "https://media.way2quran.com";

var RECITERS = [
  {
    id: "yasser_al_dosary_hafs_an_asim",
    name: "Yasser Al Dosary",
    specifier: "yasser-al-dosary/hafs-an-asim"
  },
  {
    id: "muhammad_siddiq_al_minshawi_hafs_an_asim",
    name: "Muhammad Siddiq Al Minshawi",
    specifier: "muhammad-siddiq-al-minshawi/hafs-an-asim"
  },
  {
    id: "abdul_basit_abdul_samad_hafs_an_asim",
    name: "Abdul Basit Abdul Samad",
    specifier: "abdul-basit-abdul-samad/hafs-an-asim"
  },
  {
    id: "mahmoud_khalil_al_hosary_reciter_hafs_an_asim",
    name: "Mahmoud Khalil Al Hosary",
    specifier: "mahmoud-khalil-al-hosary-(reciter)/hafs-an-asim"
  },
  {
    id: "mishary_alafasy_hafs_an_asim",
    name: "Mishari Rashid al-Afasy",
    specifier: "mishary-alafasy/hafs-an-asim"
  },
  {
    id: "saud_al_shuraim_hafs_an_asim",
    name: "Saud Al Shuraim",
    specifier: "saud-al-shuraim/hafs-an-asim"
  },
  {
    id: "ahmed_al_nafis_hafs_an_asim",
    name: "Ahmad Al Nufais",
    specifier: "ahmed-al-nafis/hafs-an-asim"
  },
  {
    id: "naser_al_katamy_hafs_an_asim",
    name: "Nasser Al Qatami",
    specifier: "naser-al-katamy/hafs-an-asim"
  },
  {
    id: "ali_jaber_hafs_an_asim",
    name: "Ali Jaber",
    specifier: "ali-jaber/hafs-an-asim"
  },
  {
    id: "ahmed_bin_talib_hamid_hafs_an_asim",
    name: "Ahmed bin Talib Hameed",
    specifier: "ahmed-bin-talib-hamid/hafs-an-asim"
  },
  {
    id: "mohamed_ayoub_hafs_an_asim",
    name: "Muhammad Ayyub",
    specifier: "mohamed-ayoub/hafs-an-asim"
  },
  {
    id: "badr_al_turki_hafs_an_asim",
    name: "Badr Al Turki",
    specifier: "badr-al-turki/hafs-an-asim"
  },
  {
    id: "maher_almaikulai_hafs_an_asim",
    name: "Mahir Al Muaiqly",
    specifier: "maher-almaikulai/hafs-an-asim"
  },
  {
    id: "saad_al_ghamdi_hafs_an_asim",
    name: "Saad Al Ghamdi",
    specifier: "saad-al-ghamdi/hafs-an-asim"
  },
  {
    id: "haitham_al_dukhin_hafs_an_asim",
    name: "Haitham Al Dukhain",
    specifier: "haitham-al-dukhin/hafs-an-asim"
  },
  {
    id: "anas_bin_saleh_al_malik_hafs_an_asim",
    name: "Anas Bin Saleh Al Malik",
    specifier: "anas-bin-saleh-al-malik/hafs-an-asim",
    availableSurahs: [2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 22, 23, 24, 26, 27, 28, 29, 30, 31, 32, 33, 34, 35, 36, 37, 38, 39, 40, 41, 42, 43, 44, 45, 46, 47, 48, 49, 50, 51, 52, 53, 54, 55, 56, 57, 58, 59, 60, 61, 62, 63, 64, 65, 66, 67, 68, 69, 70, 71, 72, 73, 74, 75, 76, 77, 78, 79, 80, 81, 82, 83, 84, 85, 86, 87, 88, 89, 90, 91, 92, 93, 96, 98],
    unpaddedSurahs: [10, 12, 13, 14, 15, 28, 31, 32, 35, 37, 46, 47, 48, 56, 57, 58, 59, 60, 61, 62, 63, 64, 66, 67, 68, 69, 70, 71, 72, 73, 74, 75, 76, 77, 78, 79, 80, 81, 82, 83, 84, 85, 86, 87, 88, 89, 90, 91, 92, 96, 98]
  },
  {
    id: "omar_diaa_al_din_hafs_an_asim",
    name: "Omar Diaa Al Deen",
    specifier: "omar-diaa-al-din/hafs-an-asim",
    availableSurahs: [2, 3, 4, 5, 6, 8, 9, 10, 12, 14, 15, 17, 18, 19, 20, 23, 24, 25, 29, 31, 32, 33, 34, 35, 36, 37, 38, 40, 41, 44, 46, 47, 49, 50, 53, 55, 56, 57, 58, 59, 60, 61, 62, 63, 64, 66, 67, 68, 69, 70, 71, 72, 73, 74, 75, 76, 77, 78]
  },
  {
    id: "mohamed_ellhidan_hafs_an_asim",
    name: "Muhammad Al Luhaidan",
    specifier: "mohamed-ellhidan/hafs-an-asim"
  },
  {
    id: "bandar_balila_hafs_an_asim",
    name: "Bandar Balila",
    specifier: "bandar-balila/hafs-an-asim"
  },
  {
    id: "idris_abkar_hafs_an_asim",
    name: "Idris Abkar",
    specifier: "idris-abkar/hafs-an-asim",
    unpaddedSurahs: [9, 27, 28, 32, 33, 34, 35, 36, 41, 45, 46, 49, 50, 51, 52, 53, 54, 55, 56, 57, 58, 59, 60, 61, 62, 63, 64, 65, 66, 67, 68, 69, 70, 71, 72, 73, 74, 75, 76, 77, 78, 79, 80, 81, 82, 83, 84, 85, 86, 87, 88, 89, 90, 91, 92, 93, 94, 95, 96, 97, 98, 99]
  },
  {
    id: "abu_bakr_al_shatri_hafs_an_asim",
    name: "Abu Bakr Al Shatri",
    specifier: "abu-bakr-al-shatri/hafs-an-asim"
  },
  {
    id: "yousef_bin_muhammad_al_saqir_hafs_an_asim",
    name: "Yousef Al-Soqier",
    specifier: "yousef-bin-muhammad-al-saqir/hafs-an-asim",
    availableSurahs: [1, 2, 3, 4, 5, 6, 7, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 26, 27, 31, 32, 36, 37, 38, 40, 41, 42, 44, 45, 46, 47, 49, 50, 51, 52, 53, 54, 55, 56, 61, 62, 63, 67, 68, 69, 71, 72, 73, 74, 75, 76, 77, 78, 79, 80, 81, 82, 83, 84, 85, 86, 87, 88, 89, 90, 91, 92, 93, 94, 95, 96, 98, 99, 100, 101, 102, 103, 104, 105, 106, 107, 108, 109, 110, 111, 112, 113, 114],
    unpaddedSurahs: [1, 2, 3, 4, 5, 6, 7, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 26, 27, 31, 32, 36, 37, 38, 40, 41, 42, 44, 45, 46, 47, 49, 50, 51, 52, 53, 54, 55, 56, 61, 62, 63, 67, 68, 69, 71, 72, 73, 74, 75, 76, 77, 78, 79, 80, 81, 82, 83, 84, 85, 86, 87, 88, 89, 90, 91, 92, 93, 94, 95, 96, 98, 99]
  },
  {
    id: "fares_abbad_hafs_an_asim",
    name: "Fares Abbad",
    specifier: "fares-abbad/hafs-an-asim"
  },
  {
    id: "abdul_rahman_al_majid_hafs_an_asim",
    name: "Abdul Rahman Al Majid",
    specifier: "abdul-rahman-al-majid/hafs-an-asim"
  },
  {
    id: "raad_al_kurdi_hafs_an_asim",
    name: "Raad Al Kurdi",
    specifier: "raad-al-kurdi/hafs-an-asim"
  },
  {
    id: "fatih_sefercik_hafs_an_asim",
    name: "Fatih Seferagic",
    specifier: "fatih-sefercik/hafs-an-asim"
  },
  {
    id: "muhammad_dybyrwf_hafs_an_asim",
    name: "Muhammad Dibirov",
    specifier: "muhammad-dybyrwf/hafs-an-asim",
    availableSurahs: [2, 12, 13, 17, 18, 19, 20, 24, 26, 27, 31, 32, 36, 37, 41, 44, 50, 53, 55, 56, 67, 68, 70, 72, 75, 76, 79, 89]
  },
  {
    id: "abdullah_al_juhani_hafs_an_asim",
    name: "Abdullah Al Juhani",
    specifier: "abdullah-al-juhani/hafs-an-asim"
  },
  {
    id: "rashid_ahmed_al_arkani_hafs_an_asim",
    name: "Rashid Al Arkani",
    specifier: "rashid-ahmed-al-arkani/hafs-an-asim"
  },
  {
    id: "al_waleed_al_shamsan_hafs_an_asim",
    name: "Waleed Al Shamsan",
    specifier: "al-waleed-al-shamsan/hafs-an-asim",
    availableSurahs: [1, 8, 11, 17, 19, 20, 24, 25, 26, 29, 30, 31, 32, 33, 35, 36, 37, 41, 42, 43, 44, 45, 47, 48, 49, 50, 51, 52, 53, 54, 55, 56, 57, 58, 59, 60, 62, 63, 64, 65, 66, 67, 68, 70, 75, 76, 78, 81, 82, 85, 86, 93, 94, 95, 96, 97, 98, 99, 100, 101, 102, 103, 104, 105, 106, 107, 108, 109, 110, 111, 112, 113, 114]
  },
  {
    id: "anas_al_emadi_hafs_an_asim",
    name: "Anas Al Emadi",
    specifier: "anas-al-emadi/hafs-an-asim",
    availableSurahs: [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 24, 25, 26, 27, 28, 29, 30, 31, 32, 33, 35, 36, 37, 38, 39, 40, 41, 42, 43, 45, 46, 47, 48, 49, 50, 51, 52, 53, 54, 55, 56, 57, 58, 59, 61, 62, 64, 65, 66, 67, 68, 69, 70, 71, 72, 73, 74, 75, 77, 78, 79, 80, 81, 82, 83, 84, 85, 86, 87, 88, 89, 90, 91, 92, 93, 94, 95, 96, 97, 98, 99, 100, 101, 103, 104, 105, 106, 107, 108, 109, 110, 111, 112, 113, 114]
  },
  {
    id: "wadih_al_yamani_hafs_an_asim",
    name: "Wadee Al Yamani",
    specifier: "wadih-al-yamani/hafs-an-asim"
  },
  {
    id: "ahmed_al_saeed_mandour_hafs_an_asim",
    name: "Ahmed Al Saeed Mandour",
    specifier: "ahmed-al-saeed-mandour/hafs-an-asim",
    availableSurahs: [1, 2, 3, 4, 5, 6, 7, 8, 10, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26, 27, 28, 29, 30, 31, 32, 35, 36, 37, 38, 39, 40, 41, 42, 44, 45, 46, 47, 49, 50, 52, 53, 54, 55, 56, 57, 61, 62, 63, 64, 65, 66, 67, 68, 69, 72, 73, 74, 75, 76, 78, 84, 85, 86, 89, 91, 95, 96, 97, 98, 102, 103]
  },
  {
    id: "nabil_al_rifai_hafs_an_asim",
    name: "Nabil Ar-Rifai",
    specifier: "nabil-al-rifai/hafs-an-asim"
  },
  {
    id: "abdelmanan_abdelhalim_falata_hafs_an_asim",
    name: "Abdelmanan Abdelhalim Falata",
    specifier: "abdelmanan-abdelhalim-falata/hafs-an-asim"
  },
  {
    id: "ibi_idris_hafs_an_asim",
    name: "Ibrahim Idris",
    specifier: "ibi-idris/hafs-an-asim",
    availableSurahs: [78, 79, 80, 81, 82, 83, 84, 85, 86, 87, 88, 89, 90, 91, 92, 93, 94, 95, 96, 97, 98, 99, 100, 101, 102, 103, 104, 105, 106, 107, 108, 109, 110, 111]
  },
  {
    id: "abdullah_abu_al_naja_hafs_an_asim",
    name: "Abdullah Abu Al Naja",
    specifier: "abdullah-abu-al-naja/hafs-an-asim",
    availableSurahs: [1, 20, 34, 50, 69, 70, 71, 72, 73, 74, 75, 76, 87, 99, 109, 110, 112]
  },
  {
    id: "ali_salah_omar_hafs_an_asim",
    name: "Ali Salah Omar",
    specifier: "ali-salah-omar/hafs-an-asim",
    availableSurahs: [1, 12, 13, 14, 15, 18, 19, 23, 25, 32, 34, 35, 36, 38, 39, 40, 44, 46, 47, 48, 49, 50, 51, 55, 57, 58, 59, 60, 61, 62, 63, 64, 65, 66, 67, 68, 69, 70, 71, 73, 75, 76, 77, 79, 80, 83, 86, 88, 91, 92, 97, 112],
    unpaddedSurahs: [23, 40, 55, 97]
  },
  {
    id: "mohammed_yahya_tahir_hafs_an_asim",
    name: "Mohammed Yahya Tahir",
    specifier: "mohammed-yahya-tahir/hafs-an-asim"
  },
  {
    id: "ahmed_al_agamy_hafs_an_asim",
    name: "Ahmed Al Agamy",
    specifier: "ahmed-al-agamy/hafs-an-asim"
  },
  {
    id: "asim_al_luhaidan_hafs_an_asim",
    name: "Asim Al Luhaidan",
    specifier: "asim-al-luhaidan/hafs-an-asim"
  },
  {
    id: "salah_msly_hafs_an_asim",
    name: "Salah Musalli",
    specifier: "salah-msly/hafs-an-asim",
    availableSurahs: [50, 67, 68, 69, 70, 71, 72, 73, 74, 75, 76, 77, 78, 79, 80, 81, 82, 83, 84, 85, 86, 87, 88, 89, 90, 91, 92, 93, 94, 95, 96, 97, 98, 99, 100, 101, 102, 103, 104, 105, 106, 107, 108, 109, 110, 111, 112, 113, 114]
  },
  {
    id: "anas_al_maiman_hafs_an_asim",
    name: "Anas Al Maiman",
    specifier: "anas-al-maiman/hafs-an-asim"
  },
  {
    id: "fahd_al_kandari_hafs_an_asim",
    name: "Fahd Al Kandari",
    specifier: "fahd-al-kandari/hafs-an-asim",
    availableSurahs: [1, 2, 6, 12, 14, 17, 18, 19, 22, 23, 30, 31, 32, 36, 42, 51, 52, 53, 54, 55, 56, 57, 58, 59, 60, 61, 62, 63, 64, 66, 67, 68, 69, 70, 71, 72, 73, 74, 75, 76, 77, 78, 79, 80, 81, 82, 83, 84, 85, 86, 87, 88, 89, 90, 91, 92, 93, 94, 95, 96, 97, 98, 99, 100, 101, 102, 103, 104, 105, 106, 107, 108, 109, 110, 111, 112, 113, 114],
    unpaddedSurahs: [18, 54, 74, 76]
  },
  {
    id: "umar_sildinskiy_hafs_an_asim",
    name: "Umar Sildinskiy",
    specifier: "umar-sildinskiy/hafs-an-asim",
    availableSurahs: [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 17, 18, 19, 20, 21, 22, 23, 24, 25, 28, 29, 30, 31, 32, 33, 34, 35, 36, 37, 38, 39, 40, 41, 42, 43, 44, 45, 46, 47, 48, 49, 50, 51, 52, 53, 54, 55, 56, 57, 58, 59, 60, 61, 62, 63, 64, 65, 66, 67, 68, 69, 70, 71, 72, 73, 74, 75, 76, 77, 78, 79, 80, 81, 82, 83, 84, 85, 86, 87, 88, 89, 90, 91, 92, 93, 94, 95, 96, 97, 98, 99, 100, 101, 102, 103, 104, 105, 106, 107, 108, 109, 110, 111, 112, 113, 114]
  },
  {
    id: "osama_muhammad_abu_zaid_hafs_an_asim",
    name: "Osama Abu Zaid",
    specifier: "osama-muhammad-abu-zaid/hafs-an-asim"
  }
];

var NO_OF_SURAHS = 114;

var SURAHS = [
  { number: 1, name: "Al-Fatihah", ayahs: 7 },
  { number: 2, name: "Al-Baqarah", ayahs: 286 },
  { number: 3, name: "Ali 'Imran", ayahs: 200 },
  { number: 4, name: "An-Nisa", ayahs: 176 },
  { number: 5, name: "Al-Ma'idah", ayahs: 120 },
  { number: 6, name: "Al-An'am", ayahs: 165 },
  { number: 7, name: "Al-A'raf", ayahs: 206 },
  { number: 8, name: "Al-Anfal", ayahs: 75 },
  { number: 9, name: "At-Tawbah", ayahs: 129 },
  { number: 10, name: "Yunus", ayahs: 109 },
  { number: 11, name: "Hud", ayahs: 123 },
  { number: 12, name: "Yusuf", ayahs: 111 },
  { number: 13, name: "Ar-Ra'd", ayahs: 43 },
  { number: 14, name: "Ibrahim", ayahs: 52 },
  { number: 15, name: "Al-Hijr", ayahs: 99 },
  { number: 16, name: "An-Nahl", ayahs: 128 },
  { number: 17, name: "Al-Isra", ayahs: 111 },
  { number: 18, name: "Al-Kahf", ayahs: 110 },
  { number: 19, name: "Maryam", ayahs: 98 },
  { number: 20, name: "Taha", ayahs: 135 },
  { number: 21, name: "Al-Anbya", ayahs: 112 },
  { number: 22, name: "Al-Hajj", ayahs: 78 },
  { number: 23, name: "Al-Mu'minun", ayahs: 118 },
  { number: 24, name: "An-Nur", ayahs: 64 },
  { number: 25, name: "Al-Furqan", ayahs: 77 },
  { number: 26, name: "Ash-Shu'ara", ayahs: 227 },
  { number: 27, name: "An-Naml", ayahs: 93 },
  { number: 28, name: "Al-Qasas", ayahs: 88 },
  { number: 29, name: "Al-'Ankabut", ayahs: 69 },
  { number: 30, name: "Ar-Rum", ayahs: 60 },
  { number: 31, name: "Luqman", ayahs: 34 },
  { number: 32, name: "As-Sajdah", ayahs: 30 },
  { number: 33, name: "Al-Ahzab", ayahs: 73 },
  { number: 34, name: "Saba", ayahs: 54 },
  { number: 35, name: "Fatir", ayahs: 45 },
  { number: 36, name: "Ya-Sin", ayahs: 83 },
  { number: 37, name: "As-Saffat", ayahs: 182 },
  { number: 38, name: "Sad", ayahs: 88 },
  { number: 39, name: "Az-Zumar", ayahs: 75 },
  { number: 40, name: "Ghafir", ayahs: 85 },
  { number: 41, name: "Fussilat", ayahs: 54 },
  { number: 42, name: "Ash-Shuraa", ayahs: 53 },
  { number: 43, name: "Az-Zukhruf", ayahs: 89 },
  { number: 44, name: "Ad-Dukhan", ayahs: 59 },
  { number: 45, name: "Al-Jathiyah", ayahs: 37 },
  { number: 46, name: "Al-Ahqaf", ayahs: 35 },
  { number: 47, name: "Muhammad", ayahs: 38 },
  { number: 48, name: "Al-Fath", ayahs: 29 },
  { number: 49, name: "Al-Hujurat", ayahs: 18 },
  { number: 50, name: "Qaf", ayahs: 45 },
  { number: 51, name: "Adh-Dhariyat", ayahs: 60 },
  { number: 52, name: "At-Tur", ayahs: 49 },
  { number: 53, name: "An-Najm", ayahs: 62 },
  { number: 54, name: "Al-Qamar", ayahs: 55 },
  { number: 55, name: "Ar-Rahman", ayahs: 78 },
  { number: 56, name: "Al-Waqi'ah", ayahs: 96 },
  { number: 57, name: "Al-Hadid", ayahs: 29 },
  { number: 58, name: "Al-Mujadila", ayahs: 22 },
  { number: 59, name: "Al-Hashr", ayahs: 24 },
  { number: 60, name: "Al-Mumtahanah", ayahs: 13 },
  { number: 61, name: "As-Saf", ayahs: 14 },
  { number: 62, name: "Al-Jumu'ah", ayahs: 11 },
  { number: 63, name: "Al-Munafiqun", ayahs: 11 },
  { number: 64, name: "At-Taghabun", ayahs: 18 },
  { number: 65, name: "At-Talaq", ayahs: 12 },
  { number: 66, name: "At-Tahrim", ayahs: 12 },
  { number: 67, name: "Al-Mulk", ayahs: 30 },
  { number: 68, name: "Al-Qalam", ayahs: 52 },
  { number: 69, name: "Al-Haqqah", ayahs: 52 },
  { number: 70, name: "Al-Ma'arij", ayahs: 44 },
  { number: 71, name: "Nuh", ayahs: 28 },
  { number: 72, name: "Al-Jinn", ayahs: 28 },
  { number: 73, name: "Al-Muzzammil", ayahs: 20 },
  { number: 74, name: "Al-Muddaththir", ayahs: 56 },
  { number: 75, name: "Al-Qiyamah", ayahs: 40 },
  { number: 76, name: "Al-Insan", ayahs: 31 },
  { number: 77, name: "Al-Mursalat", ayahs: 50 },
  { number: 78, name: "An-Naba", ayahs: 40 },
  { number: 79, name: "An-Nazi'at", ayahs: 46 },
  { number: 80, name: "'Abasa", ayahs: 42 },
  { number: 81, name: "At-Takwir", ayahs: 29 },
  { number: 82, name: "Al-Infitar", ayahs: 19 },
  { number: 83, name: "Al-Mutaffifin", ayahs: 36 },
  { number: 84, name: "Al-Inshiqaq", ayahs: 25 },
  { number: 85, name: "Al-Buruj", ayahs: 22 },
  { number: 86, name: "At-Tariq", ayahs: 17 },
  { number: 87, name: "Al-A'la", ayahs: 19 },
  { number: 88, name: "Al-Ghashiyah", ayahs: 26 },
  { number: 89, name: "Al-Fajr", ayahs: 30 },
  { number: 90, name: "Al-Balad", ayahs: 20 },
  { number: 91, name: "Ash-Shams", ayahs: 15 },
  { number: 92, name: "Al-Layl", ayahs: 21 },
  { number: 93, name: "Ad-Duhaa", ayahs: 11 },
  { number: 94, name: "Ash-Sharh", ayahs: 8 },
  { number: 95, name: "At-Tin", ayahs: 8 },
  { number: 96, name: "Al-'Alaq", ayahs: 19 },
  { number: 97, name: "Al-Qadr", ayahs: 5 },
  { number: 98, name: "Al-Bayyinah", ayahs: 8 },
  { number: 99, name: "Az-Zalzalah", ayahs: 8 },
  { number: 100, name: "Al-'Adiyat", ayahs: 11 },
  { number: 101, name: "Al-Qari'ah", ayahs: 11 },
  { number: 102, name: "At-Takathur", ayahs: 8 },
  { number: 103, name: "Al-'Asr", ayahs: 3 },
  { number: 104, name: "Al-Humazah", ayahs: 9 },
  { number: 105, name: "Al-Fil", ayahs: 5 },
  { number: 106, name: "Quraysh", ayahs: 4 },
  { number: 107, name: "Al-Ma'un", ayahs: 7 },
  { number: 108, name: "Al-Kawthar", ayahs: 3 },
  { number: 109, name: "Al-Kafirun", ayahs: 6 },
  { number: 110, name: "An-Nasr", ayahs: 3 },
  { number: 111, name: "Al-Masad", ayahs: 5 },
  { number: 112, name: "Al-Ikhlas", ayahs: 4 },
  { number: 113, name: "Al-Falaq", ayahs: 5 },
  { number: 114, name: "An-Nas", ayahs: 6 }
];

// Zero-padded 3-digit surah number for API URLs and local filenames only.
function padSurah(num) {
  var s = String(num);
  while (s.length < 3) s = "0" + s;
  return s;
}

function getSurah(num) {
  var idx = num - 1;
  if (idx >= 0 && idx < SURAHS.length) return SURAHS[idx];
  return SURAHS[0];
}

function getReciter(id) {
  if (!RECITERS || RECITERS.length === 0) {
    return { id: "", name: "No reciter", specifier: "" };
  }
  for (var i = 0; i < RECITERS.length; i++) {
    if (RECITERS[i].id === id) return RECITERS[i];
  }
  return RECITERS[0];
}

function isSurahAvailable(reciter, surahNum) {
  if (!reciter || !Array.isArray(reciter.availableSurahs)) return true;
  return reciter.availableSurahs.indexOf(surahNum) !== -1;
}

function formatDuration(seconds) {
  var total = Math.max(0, Math.floor(seconds || 0));
  if (total < 60) {
    return total + " sec";
  }
  if (total < 3600) {
    var mins = Math.floor(total / 60);
    var secs = total % 60;
    return secs === 0 ? (mins + " min") : (mins + " min " + secs + " sec");
  }
  var hrs = Math.floor(total / 3600);
  var remMins = Math.floor((total % 3600) / 60);
  return remMins === 0 ? (hrs + " hr") : (hrs + " hr " + remMins + " min");
}

function formatBytes(bytes) {
  var b = Number(bytes || 0);
  if (isNaN(b) || b <= 0) return "Unknown size";
  if (b < 1024) return b + " B";
  if (b < 1024 * 1024) return (b / 1024).toFixed(1) + " KB";
  if (b < 1024 * 1024 * 1024) return (b / (1024 * 1024)).toFixed(2) + " MB";
  return (b / (1024 * 1024 * 1024)).toFixed(2) + " GB";
}

function buildAudioUrl(baseUrl, specifier, surahNum, reciter) {
  var cleanBase = String(baseUrl || DEFAULT_BASE_URL).replace(/\/+$/, "");
  var useUnpadded = reciter && Array.isArray(reciter.unpaddedSurahs) && reciter.unpaddedSurahs.indexOf(surahNum) !== -1;
  var filePart = useUnpadded ? String(surahNum) : padSurah(surahNum);
  return cleanBase + "/" + specifier + "/" + filePart + ".mp3";
}
