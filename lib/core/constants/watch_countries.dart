/// Country names for the region line in "Where to watch", with the article each
/// needs in a sentence ("in the United States"). Covers TMDB's provider regions.
const Map<String, String> kWatchCountryNames = {
  'AD': 'Andorra',
  'AE': 'the United Arab Emirates',
  'AG': 'Antigua and Barbuda',
  'AL': 'Albania',
  'AO': 'Angola',
  'AR': 'Argentina',
  'AT': 'Austria',
  'AU': 'Australia',
  'AZ': 'Azerbaijan',
  'BA': 'Bosnia and Herzegovina',
  'BB': 'Barbados',
  'BD': 'Bangladesh',
  'BE': 'Belgium',
  'BF': 'Burkina Faso',
  'BG': 'Bulgaria',
  'BH': 'Bahrain',
  'BM': 'Bermuda',
  'BO': 'Bolivia',
  'BR': 'Brazil',
  'BS': 'the Bahamas',
  'BY': 'Belarus',
  'BZ': 'Belize',
  'CA': 'Canada',
  'CD': 'DR Congo',
  'CH': 'Switzerland',
  'CI': 'Ivory Coast',
  'CL': 'Chile',
  'CM': 'Cameroon',
  'CO': 'Colombia',
  'CR': 'Costa Rica',
  'CU': 'Cuba',
  'CV': 'Cape Verde',
  'CY': 'Cyprus',
  'CZ': 'Czechia',
  'DE': 'Germany',
  'DK': 'Denmark',
  'DO': 'the Dominican Republic',
  'DZ': 'Algeria',
  'EC': 'Ecuador',
  'EE': 'Estonia',
  'EG': 'Egypt',
  'ES': 'Spain',
  'ET': 'Ethiopia',
  'FI': 'Finland',
  'FJ': 'Fiji',
  'FR': 'France',
  'GB': 'the United Kingdom',
  'GF': 'French Guiana',
  'GG': 'Guernsey',
  'GH': 'Ghana',
  'GI': 'Gibraltar',
  'GQ': 'Equatorial Guinea',
  'GR': 'Greece',
  'GT': 'Guatemala',
  'GY': 'Guyana',
  'HK': 'Hong Kong',
  'HN': 'Honduras',
  'HR': 'Croatia',
  'HU': 'Hungary',
  'ID': 'Indonesia',
  'IE': 'Ireland',
  'IL': 'Israel',
  'IN': 'India',
  'IQ': 'Iraq',
  'IS': 'Iceland',
  'IT': 'Italy',
  'JM': 'Jamaica',
  'JO': 'Jordan',
  'JP': 'Japan',
  'KE': 'Kenya',
  'KR': 'South Korea',
  'KW': 'Kuwait',
  'KZ': 'Kazakhstan',
  'LB': 'Lebanon',
  'LC': 'Saint Lucia',
  'LI': 'Liechtenstein',
  'LK': 'Sri Lanka',
  'LT': 'Lithuania',
  'LU': 'Luxembourg',
  'LV': 'Latvia',
  'LY': 'Libya',
  'MA': 'Morocco',
  'MC': 'Monaco',
  'MD': 'Moldova',
  'ME': 'Montenegro',
  'MG': 'Madagascar',
  'MK': 'North Macedonia',
  'ML': 'Mali',
  'MM': 'Myanmar',
  'MN': 'Mongolia',
  'MT': 'Malta',
  'MU': 'Mauritius',
  'MW': 'Malawi',
  'MX': 'Mexico',
  'MY': 'Malaysia',
  'MZ': 'Mozambique',
  'NE': 'Niger',
  'NG': 'Nigeria',
  'NI': 'Nicaragua',
  'NL': 'the Netherlands',
  'NO': 'Norway',
  'NP': 'Nepal',
  'NZ': 'New Zealand',
  'OM': 'Oman',
  'PA': 'Panama',
  'PE': 'Peru',
  'PF': 'French Polynesia',
  'PG': 'Papua New Guinea',
  'PH': 'the Philippines',
  'PK': 'Pakistan',
  'PL': 'Poland',
  'PR': 'Puerto Rico',
  'PS': 'Palestine',
  'PT': 'Portugal',
  'PY': 'Paraguay',
  'QA': 'Qatar',
  'RO': 'Romania',
  'RS': 'Serbia',
  'RU': 'Russia',
  'SA': 'Saudi Arabia',
  'SC': 'the Seychelles',
  'SE': 'Sweden',
  'SG': 'Singapore',
  'SI': 'Slovenia',
  'SK': 'Slovakia',
  'SM': 'San Marino',
  'SN': 'Senegal',
  'SV': 'El Salvador',
  'TC': 'the Turks and Caicos Islands',
  'TD': 'Chad',
  'TH': 'Thailand',
  'TN': 'Tunisia',
  'TR': 'Türkiye',
  'TT': 'Trinidad and Tobago',
  'TW': 'Taiwan',
  'TZ': 'Tanzania',
  'UA': 'Ukraine',
  'UG': 'Uganda',
  'US': 'the United States',
  'UY': 'Uruguay',
  'UZ': 'Uzbekistan',
  'VA': 'Vatican City',
  'VE': 'Venezuela',
  'VN': 'Vietnam',
  'XK': 'Kosovo',
  'YE': 'Yemen',
  'ZA': 'South Africa',
  'ZM': 'Zambia',
  'ZW': 'Zimbabwe',
};

/// IANA time zones by country, space separated. From Android's `tzlookup.xml`,
/// plus the older names some phones still report (such as `Asia/Calcutta`).
const Map<String, String> kCountryTimeZones = {
  'AD':
      'Europe/Andorra',
  'AE':
      'Asia/Dubai',
  'AG':
      'America/Antigua',
  'AL':
      'Europe/Tirane',
  'AO':
      'Africa/Luanda',
  'AR':
      'America/Argentina/Buenos_Aires America/Argentina/Cordoba '
      'America/Argentina/Salta America/Argentina/Jujuy '
      'America/Argentina/Tucuman America/Argentina/Catamarca '
      'America/Argentina/La_Rioja America/Argentina/San_Juan '
      'America/Argentina/Mendoza America/Argentina/San_Luis '
      'America/Argentina/Rio_Gallegos America/Argentina/Ushuaia '
      'America/Buenos_Aires',
  'AT':
      'Europe/Vienna',
  'AU':
      'Australia/Sydney Australia/Melbourne Australia/Brisbane '
      'Australia/Hobart Australia/Currie Australia/Lindeman '
      'Antarctica/Macquarie Australia/Lord_Howe Australia/Adelaide '
      'Australia/Broken_Hill Australia/Darwin Australia/Perth '
      'Australia/Eucla',
  'AZ':
      'Asia/Baku',
  'BA':
      'Europe/Sarajevo',
  'BB':
      'America/Barbados',
  'BD':
      'Asia/Dhaka Asia/Dacca',
  'BE':
      'Europe/Brussels',
  'BF':
      'Africa/Ouagadougou',
  'BG':
      'Europe/Sofia',
  'BH':
      'Asia/Bahrain',
  'BM':
      'Atlantic/Bermuda',
  'BO':
      'America/La_Paz',
  'BR':
      'America/Noronha America/Sao_Paulo America/Belem America/Fortaleza '
      'America/Recife America/Araguaina America/Maceio America/Bahia '
      'America/Santarem America/Manaus America/Campo_Grande '
      'America/Cuiaba America/Porto_Velho America/Boa_Vista '
      'America/Eirunepe America/Rio_Branco',
  'BS':
      'America/Nassau',
  'BY':
      'Europe/Minsk',
  'BZ':
      'America/Belize',
  'CA':
      'America/St_Johns America/Halifax America/Glace_Bay America/Moncton '
      'America/Goose_Bay America/Blanc-Sablon America/Toronto '
      'America/Nipigon America/Thunder_Bay America/Iqaluit '
      'America/Pangnirtung America/Atikokan America/Winnipeg '
      'America/Regina America/Rankin_Inlet America/Rainy_River '
      'America/Swift_Current America/Resolute America/Edmonton '
      'America/Cambridge_Bay America/Yellowknife America/Inuvik '
      'America/Dawson_Creek America/Creston America/Fort_Nelson '
      'America/Vancouver America/Whitehorse America/Dawson',
  'CD':
      'Africa/Lubumbashi Africa/Kinshasa',
  'CH':
      'Europe/Zurich',
  'CI':
      'Africa/Abidjan',
  'CL':
      'America/Punta_Arenas America/Santiago Pacific/Easter '
      'America/Coyhaique',
  'CM':
      'Africa/Douala',
  'CO':
      'America/Bogota',
  'CR':
      'America/Costa_Rica',
  'CU':
      'America/Havana',
  'CV':
      'Atlantic/Cape_Verde',
  'CY':
      'Asia/Nicosia Asia/Famagusta',
  'CZ':
      'Europe/Prague',
  'DE':
      'Europe/Berlin Europe/Busingen',
  'DK':
      'Europe/Copenhagen',
  'DO':
      'America/Santo_Domingo',
  'DZ':
      'Africa/Algiers',
  'EC':
      'America/Guayaquil Pacific/Galapagos',
  'EE':
      'Europe/Tallinn',
  'EG':
      'Africa/Cairo',
  'ES':
      'Europe/Madrid Africa/Ceuta Atlantic/Canary',
  'ET':
      'Africa/Addis_Ababa',
  'FI':
      'Europe/Helsinki',
  'FJ':
      'Pacific/Fiji',
  'FR':
      'Europe/Paris',
  'GB':
      'Europe/London',
  'GF':
      'America/Cayenne',
  'GG':
      'Europe/Guernsey',
  'GH':
      'Africa/Accra',
  'GI':
      'Europe/Gibraltar',
  'GQ':
      'Africa/Malabo',
  'GR':
      'Europe/Athens',
  'GT':
      'America/Guatemala',
  'GY':
      'America/Guyana',
  'HK':
      'Asia/Hong_Kong',
  'HN':
      'America/Tegucigalpa',
  'HR':
      'Europe/Zagreb',
  'HU':
      'Europe/Budapest',
  'ID':
      'Asia/Jayapura Asia/Makassar Asia/Jakarta Asia/Pontianak '
      'Asia/Ujung_Pandang',
  'IE':
      'Europe/Dublin',
  'IL':
      'Asia/Jerusalem Asia/Tel_Aviv',
  'IN':
      'Asia/Kolkata Asia/Calcutta',
  'IQ':
      'Asia/Baghdad',
  'IS':
      'Atlantic/Reykjavik',
  'IT':
      'Europe/Rome',
  'JM':
      'America/Jamaica',
  'JO':
      'Asia/Amman',
  'JP':
      'Asia/Tokyo',
  'KE':
      'Africa/Nairobi',
  'KR':
      'Asia/Seoul',
  'KW':
      'Asia/Kuwait',
  'KZ':
      'Asia/Almaty Asia/Qyzylorda Asia/Aqtau Asia/Oral Asia/Aqtobe '
      'Asia/Atyrau Asia/Qostanay',
  'LB':
      'Asia/Beirut',
  'LC':
      'America/St_Lucia',
  'LI':
      'Europe/Vaduz',
  'LK':
      'Asia/Colombo',
  'LT':
      'Europe/Vilnius',
  'LU':
      'Europe/Luxembourg',
  'LV':
      'Europe/Riga',
  'LY':
      'Africa/Tripoli',
  'MA':
      'Africa/Casablanca',
  'MC':
      'Europe/Monaco',
  'MD':
      'Europe/Chisinau',
  'ME':
      'Europe/Podgorica',
  'MG':
      'Indian/Antananarivo',
  'MK':
      'Europe/Skopje',
  'ML':
      'Africa/Bamako',
  'MM':
      'Asia/Yangon Asia/Rangoon',
  'MN':
      'Asia/Choibalsan Asia/Ulaanbaatar Asia/Hovd',
  'MT':
      'Europe/Malta',
  'MU':
      'Indian/Mauritius',
  'MW':
      'Africa/Blantyre',
  'MX':
      'America/Mexico_City America/Merida America/Monterrey '
      'America/Matamoros America/Bahia_Banderas America/Cancun '
      'America/Chihuahua America/Hermosillo America/Mazatlan '
      'America/Ojinaga America/Tijuana America/Ciudad_Juarez',
  'MY':
      'Asia/Kuala_Lumpur Asia/Kuching',
  'MZ':
      'Africa/Maputo',
  'NE':
      'Africa/Niamey',
  'NG':
      'Africa/Lagos',
  'NI':
      'America/Managua',
  'NL':
      'Europe/Amsterdam',
  'NO':
      'Europe/Oslo',
  'NP':
      'Asia/Kathmandu Asia/Katmandu',
  'NZ':
      'Pacific/Auckland Pacific/Chatham',
  'OM':
      'Asia/Muscat',
  'PA':
      'America/Panama',
  'PE':
      'America/Lima',
  'PF':
      'Pacific/Gambier Pacific/Marquesas Pacific/Tahiti',
  'PG':
      'Pacific/Port_Moresby Pacific/Bougainville',
  'PH':
      'Asia/Manila',
  'PK':
      'Asia/Karachi',
  'PL':
      'Europe/Warsaw',
  'PR':
      'America/Puerto_Rico',
  'PS':
      'Asia/Gaza Asia/Hebron',
  'PT':
      'Europe/Lisbon Atlantic/Madeira Atlantic/Azores',
  'PY':
      'America/Asuncion',
  'QA':
      'Asia/Qatar',
  'RO':
      'Europe/Bucharest',
  'RS':
      'Europe/Belgrade',
  'RU':
      'Asia/Kamchatka Asia/Anadyr Asia/Magadan Asia/Sakhalin '
      'Asia/Srednekolymsk Asia/Vladivostok Asia/Ust-Nera Asia/Yakutsk '
      'Asia/Chita Asia/Khandyga Asia/Irkutsk Asia/Krasnoyarsk '
      'Asia/Novosibirsk Asia/Barnaul Asia/Novokuznetsk Asia/Tomsk '
      'Asia/Omsk Asia/Yekaterinburg Europe/Samara Europe/Astrakhan '
      'Europe/Ulyanovsk Europe/Saratov Europe/Moscow Europe/Volgograd '
      'Europe/Kirov Europe/Simferopol Europe/Kaliningrad',
  'SA':
      'Asia/Riyadh',
  'SC':
      'Indian/Mahe',
  'SE':
      'Europe/Stockholm',
  'SG':
      'Asia/Singapore',
  'SI':
      'Europe/Ljubljana',
  'SK':
      'Europe/Bratislava',
  'SM':
      'Europe/San_Marino',
  'SN':
      'Africa/Dakar',
  'SV':
      'America/El_Salvador',
  'TC':
      'America/Grand_Turk',
  'TD':
      'Africa/Ndjamena',
  'TH':
      'Asia/Bangkok',
  'TN':
      'Africa/Tunis',
  'TR':
      'Europe/Istanbul',
  'TT':
      'America/Port_of_Spain',
  'TW':
      'Asia/Taipei',
  'TZ':
      'Africa/Dar_es_Salaam',
  'UA':
      'Europe/Kiev Europe/Uzhgorod Europe/Zaporozhye Europe/Kyiv',
  'UG':
      'Africa/Kampala',
  'US':
      'America/New_York America/Detroit America/Kentucky/Louisville '
      'America/Kentucky/Monticello America/Indiana/Indianapolis '
      'America/Indiana/Vincennes America/Indiana/Winamac '
      'America/Indiana/Marengo America/Indiana/Petersburg '
      'America/Indiana/Vevay America/Chicago America/Indiana/Knox '
      'America/Menominee America/North_Dakota/Center '
      'America/North_Dakota/New_Salem America/Indiana/Tell_City '
      'America/North_Dakota/Beulah America/Denver America/Boise '
      'America/Phoenix America/Los_Angeles America/Anchorage '
      'America/Juneau America/Yakutat America/Nome America/Metlakatla '
      'America/Sitka Pacific/Honolulu America/Adak America/Louisville '
      'America/Indianapolis',
  'UY':
      'America/Montevideo',
  'UZ':
      'Asia/Tashkent Asia/Samarkand',
  'VA':
      'Europe/Vatican',
  'VE':
      'America/Caracas',
  'VN':
      'Asia/Ho_Chi_Minh Asia/Saigon',
  'YE':
      'Asia/Aden',
  'ZA':
      'Africa/Johannesburg',
  'ZM':
      'Africa/Lusaka',
  'ZW':
      'Africa/Harare',
};
