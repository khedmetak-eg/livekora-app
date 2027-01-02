'use strict';
const MANIFEST = 'flutter-app-manifest';
const TEMP = 'flutter-temp-cache';
const CACHE_NAME = 'flutter-app-cache';

const RESOURCES = {"flutter.js": "f393d3c16b631f36852323de8e583132",
"index.html": "b852ea19aa0ff160c9eb6f6c72cf168d",
"/": "b852ea19aa0ff160c9eb6f6c72cf168d",
"version.json": "d18061d0a109de7aa93e810821783e9b",
"manifest.json": "b45419f4cea7948321b8fb3055b30d88",
"canvaskit/skwasm.wasm": "9f0c0c02b82a910d12ce0543ec130e60",
"canvaskit/canvaskit.wasm": "1f237a213d7370cf95f443d896176460",
"canvaskit/canvaskit.js.symbols": "48c83a2ce573d9692e8d970e288d75f7",
"canvaskit/chromium/canvaskit.wasm": "b1ac05b29c127d86df4bcfbf50dd902a",
"canvaskit/chromium/canvaskit.js.symbols": "a012ed99ccba193cf96bb2643003f6fc",
"canvaskit/chromium/canvaskit.js": "671c6b4f8fcc199dcc551c7bb125f239",
"canvaskit/canvaskit.js": "66177750aff65a66cb07bb44b8c6422b",
"canvaskit/skwasm.worker.js": "89990e8c92bcb123999aa81f7e203b1c",
"canvaskit/skwasm.js.symbols": "262f4827a1317abb59d71d6c587a93e2",
"canvaskit/skwasm.js": "694fda5704053957c2594de355805228",
"assets/AssetManifest.json": "91fe97a9ebf63c271caac2257bd678fa",
"assets/fonts/MaterialIcons-Regular.otf": "0a3c43b8b294d33c7f7fbc9b5871603a",
"assets/AssetManifest.bin": "5b4472dee5b30e388e11cc0a5a768ce2",
"assets/FontManifest.json": "339ab81ccf24bc4de80efe36d590a14d",
"assets/NOTICES": "59b551de2bc7e3b144a691f6ad3859bc",
"assets/assets/fonts/Cairo.ttf": "0e355a997fd3fdc3a2a5d13ba68a6fd0",
"assets/assets/data.json": "a031dae5cfb43d2bb411fd3b5933774c",
"assets/assets/leagues/portugal-primeira-liga.png": "d84d4a618def1114dc85e3c238c7c6f6",
"assets/assets/leagues/egyptian-premier-league.png": "5395698d7d03698edb2f017fa0a89943",
"assets/assets/leagues/netherlands-eredivisie.png": "67e60f097332f541ef1526e831c1a693",
"assets/assets/leagues/germany-bundesliga.png": "48f13a7cdca3ef42cf946031bce82c01",
"assets/assets/leagues/england-premier-league.png": "e7812a6d0e128680ef65005a72afa192",
"assets/assets/leagues/germany-bundesliga-2.png": "8ef491afac39dd03d28ca27fdd428438",
"assets/assets/leagues/turkey-super-lig.png": "18f26205fe5c1e6c052d9fa0d8edccae",
"assets/assets/leagues/france-ligue-1.png": "2bc62a9b395dc0607d0d015ad47cbdfb",
"assets/assets/leagues/spain-la-liga.png": "a6fccc54a9f201c6d6c720f018194713",
"assets/assets/leagues/england-championship.png": "963098819c7a6dcb31bf216f5d052d31",
"assets/assets/leagues/italy-serie-a.png": "110bf9da944ed27c34bb75096ed43572",
"assets/assets/leagues/germany-3-liga.png": "345a4653f8a8b7b9e49fcc82dd6e6148",
"assets/assets/crests/le-havre.png": "5374ff1b36b7aeb4a6758059d3d86d2e",
"assets/assets/crests/lecce.png": "bf30111d86d744f84e307175d60c52d5",
"assets/assets/crests/bolton.png": "cf4773d0e9bfd0745e513c3f878444b2",
"assets/assets/crests/ath-madrid.png": "a0f4c8c9d9793ffa6e7909519738739b",
"assets/assets/crests/mgladbach.png": "90ad4fec4cd8387044d5d5c68feedd49",
"assets/assets/crests/psv-eindhoven.png": "e8029f282ae7b1246857b1d3c9351141",
"assets/assets/crests/brentford.png": "e68ed65db745062fa96f4ec86de25fc6",
"assets/assets/crests/monaco.png": "05374698cc560b1502696f6c30d53b24",
"assets/assets/crests/mainz.png": "00b0c38e0a0725e15dea4551c90a9c0b",
"assets/assets/crests/strasbourg.png": "4f6551d1c723cf8c3938c6e4f5825852",
"assets/assets/crests/ajax.png": "5d93d4354df173c7fd00ead35986bd8b",
"assets/assets/crests/portsmouth.png": "9948b9ab76d2eeeb6072cd3c4deb1043",
"assets/assets/crests/hamburg.png": "783897c615a2aea527f893e87003b55c",
"assets/assets/crests/osasuna.png": "ca2800083a8d4e7e87147291bcb263e8",
"assets/assets/crests/bologna.png": "7544fb487f38441aaf676959f31f8a06",
"assets/assets/crests/inter.png": "752e71ca6c5318476d6fa16d4d022fec",
"assets/assets/crests/casa-pia.png": "6992554e1e4eb8eccf427ba6309cb51f",
"assets/assets/crests/augsburg.png": "fd29941a955d7e994d84ebacdd8f7ed3",
"assets/assets/crests/brest.png": "e916e1fc08f121261d511af6f2b981aa",
"assets/assets/crests/ath-bilbao.png": "a01332bc9e0a7eb9801287ebaa92ba57",
"assets/assets/crests/werder-bremen.png": "028757c86734fac37a039c38283f96f9",
"assets/assets/crests/norwich.png": "0b9918e07b817f6f4870e256c11eedd3",
"assets/assets/crests/paderborn.png": "a23a5cd6c45983069c5c857253bcc66c",
"assets/assets/crests/charlton.png": "39d36f6e93ebf78c33fe1479ebb2866e",
"assets/assets/crests/sociedad.png": "7ef214b2eff7950f9a637f23fb1e7d93",
"assets/assets/crests/le-mans.png": "76bf4b3a96c2b113c3997f68b8b44042",
"assets/assets/crests/groningen.png": "66bee68aa85bb6f86908840d010377ba",
"assets/assets/crests/sp-braga.png": "3c10ca7d0b50a00b1eaf54a040db98e4",
"assets/assets/crests/lyon.png": "5c5e7c4ad62d99a7ddb0be46d28f1baa",
"assets/assets/crests/troyes.png": "cbb5d83ae32d62d7b930a577b9c996a7",
"assets/assets/crests/west-ham.png": "d97e440fcf858e5ec8add59b8d1da7ff",
"assets/assets/crests/auxerre.png": "1ec65d25f386109e4498830d26dc9f3f",
"assets/assets/crests/utrecht.png": "23027df6ecf50415aaaf78f0fdcadc5f",
"assets/assets/crests/wrexham.png": "0b4830b2b9c35a47e0608ba7f056b65d",
"assets/assets/crests/cambuur.png": "93d079fd716ff91c5f3e390f8c167e8f",
"assets/assets/crests/la-coruna.png": "5676912fb77228ba242bb18d580958ca",
"assets/assets/crests/willem-ii.png": "87d8ae065e129f5e363290d208b49045",
"assets/assets/crests/leeds.png": "104617f0af46ceb9345bfb1071320d30",
"assets/assets/crests/alaves.png": "5490367521f5e53a95f073c4f9fec95a",
"assets/assets/crests/lens.png": "4f245e394de0c11111895120ac6b9cb5",
"assets/assets/crests/telstar.png": "fa58bc5670606596fa542c811ae86d34",
"assets/assets/crests/toulouse.png": "e19da1746be362fb90eef08c120c83e6",
"assets/assets/crests/den-haag.png": "eebdd23db47c6db263ebfd03b01417c4",
"assets/assets/crests/bournemouth.png": "f6efae12d4ff473cbb747d6f531a43a7",
"assets/assets/crests/juventus.png": "a3116267c954f084f7ce6df6651a1b27",
"assets/assets/crests/napoli.png": "979f8b112dde45373fffb270016dbec8",
"assets/assets/crests/santander.png": "e280e6b9685975c039aa5ed4bf586e85",
"assets/assets/crests/estoril.png": "9927260770bc82e6d4b8db4e4aec7dae",
"assets/assets/crests/betis.png": "22eb75c17fd399bb5ae5d7256d3cc749",
"assets/assets/crests/guimaraes.png": "5d6664d6ce200703fddb70064bcb6e11",
"assets/assets/crests/marseille.png": "ec1b3510d7a2afa28eebb6252c470dca",
"assets/assets/crests/malaga.png": "e7de2368028daf71105d6d5f444d8e8d",
"assets/assets/crests/preston.png": "853e7cff096fe5af79ad0ae2f72cc9b4",
"assets/assets/crests/torino.png": "b0c80796c00bfda3523ad1ddfd8a11e8",
"assets/assets/crests/maritimo.png": "15e36bf822dc7ffe3588366ad971b3a5",
"assets/assets/crests/ein-frankfurt.png": "19fc7fc7d11ceddffd04fac91577d39a",
"assets/assets/crests/birmingham.png": "289ee56d849f7d0852db045c9383cc7f",
"assets/assets/crests/sassuolo.png": "24d0cfe82ef380cc4ef2543c41955ddd",
"assets/assets/crests/liverpool.png": "1d49625cb90129e7e420e976f096ab95",
"assets/assets/crests/sp-lisbon.png": "09ace773b21c6d35f0fdd21a0c4e8b6e",
"assets/assets/crests/fc-koln.png": "46d64fa60052b6a7c1bb8fa69bdd008e",
"assets/assets/crests/cagliari.png": "188f4a664076476b718d463eebb10ffd",
"assets/assets/crests/elche.png": "05ad12a4c2116f8d5495859a0354e592",
"assets/assets/crests/excelsior.png": "8302469c34eb207afe94903f732f57e2",
"assets/assets/crests/cardiff.png": "c4b339c13f4e3de48364f8450a1909d8",
"assets/assets/crests/nottm-forest.png": "d1b9033e47d5e01057dc19be0a9a94ec",
"assets/assets/crests/bayern-munich.png": "2f4b78dd0b7cf7a85581d6abf331ebcd",
"assets/assets/crests/arouca.png": "c911f2fc155b21b9afc512bbb9688f30",
"assets/assets/crests/rb-leipzig.png": "e0c3d7f3814a0a0da9bb8b99e6e09d03",
"assets/assets/crests/paris-fc.png": "cddd47cd4dcfad6f38a54e28262a1171",
"assets/assets/crests/sheffield-united.png": "51d9862a1a0adc3f7ac8a86385f2630c",
"assets/assets/crests/venezia.png": "f9e351ab09d00dd7a36208f69a5b2221",
"assets/assets/crests/everton.png": "66e6c75f2357ee2db0c53a7c3eb33082",
"assets/assets/crests/sevilla.png": "9bbc61c66338677c7f6d836cde2c3062",
"assets/assets/crests/rio-ave.png": "f2d015b436b744ea2e86765743e5f54f",
"assets/assets/crests/alverca.png": "b5b311d4248b903e97708f253da45653",
"assets/assets/crests/vallecano.png": "8425eba72220c9dfe0a2a3312bc0933b",
"assets/assets/crests/sparta-rotterdam.png": "a81ae6ef551a46fb811c10d8bc3d2531",
"assets/assets/crests/levante.png": "4aba4b2bd0d8f1f53f0801228cec1c03",
"assets/assets/crests/lincoln.png": "2a85cd29186c92737a571e7328dae7e4",
"assets/assets/crests/monza.png": "a3f3db5520551e5e4db663f3148b3d44",
"assets/assets/crests/nacional.png": "73073a1a1f7b4f474c0703231c94e462",
"assets/assets/crests/bristol-city.png": "70dc6b6c1b5ae0738e42351a947ab3d6",
"assets/assets/crests/leverkusen.png": "7a6288033f314e22f688485ed4322bed",
"assets/assets/crests/brighton.png": "b41a7d1b3c6fd9a06c1594619dbd5bca",
"assets/assets/crests/fiorentina.png": "a14e0a0cc3c454574ad6ae7fd61a8523",
"assets/assets/crests/lille.png": "3c4b58aeaa0c1462d5f9db79d67bc43d",
"assets/assets/crests/frosinone.png": "cca33dc693788f0876263034b9507c65",
"assets/assets/crests/elversberg.png": "a05895f0a1520bfb55b677ede37d8eba",
"assets/assets/crests/estrela.png": "827438c4c21d5068348eeb8bcfa058d3",
"assets/assets/crests/tottenham.png": "19369dc5df70f753c755efd2efe4bb45",
"assets/assets/crests/famalicao.png": "bebe24a4643f3304836772cecd37beae",
"assets/assets/crests/twente.png": "a6d3e92fd17dab03a2f50c3bc2eb1d0a",
"assets/assets/crests/for-sittard.png": "054b55d384f80416d8a453c7919edbde",
"assets/assets/crests/valencia.png": "04181367f8a855d5354714923deacbd9",
"assets/assets/crests/millwall.png": "7fadeb08828ef0e98a6bcd3bca92a857",
"assets/assets/crests/ipswich.png": "11f4b38df1436ca3f43404a917dccfdb",
"assets/assets/crests/chelsea.png": "d3363722af0faca779c5a92a6d949032",
"assets/assets/crests/union-berlin.png": "d5727f96bb966cb441827c8b2a00fe4a",
"assets/assets/crests/nijmegen.png": "1abd303aabf6057beb8eb389405e4a66",
"assets/assets/crests/celta.png": "2207d531391170c8cbfc2c08bf670191",
"assets/assets/crests/santa-clara.png": "5b2c63a2916bebfb31815f0af4b557fc",
"assets/assets/crests/rennes.png": "e7559e15458a3ca95af40007df350143",
"assets/assets/crests/nice.png": "25c741042209b4236f1f9c21958ba1ee",
"assets/assets/crests/burnley.png": "6d47a0a1df06f101bbfbf72a89def130",
"assets/assets/crests/zwolle.png": "8d7d953d83297a9e8004952501285c42",
"assets/assets/crests/aston-villa.png": "7b563bd971ebd15852c72b8b62ce9857",
"assets/assets/crests/milan.png": "6265618f79940a3ef416cc20b6afec19",
"assets/assets/crests/freiburg.png": "ca7d5d5a94e3516f94013bd40690c61c",
"assets/assets/crests/lazio.png": "d9badda7201b70730d52eb5d510e21e3",
"assets/assets/crests/crystal-palace.png": "8f9ede945fd14a3a031f57dfe3921f6f",
"assets/assets/crests/villarreal.png": "7afa58389b1f29734cf2dfb36d75853d",
"assets/assets/crests/roma.png": "6b53ed0ed7f3bc8630433b571ae96dbc",
"assets/assets/crests/barcelona.png": "996134e3bfdac45ea7025ea35852db1c",
"assets/assets/crests/man-city.png": "45736afe604e64aa3e2386dde4664a29",
"assets/assets/crests/newcastle.png": "28b8feb3b7198d0f3503f28dbabffd89",
"assets/assets/crests/espanol.png": "174087adeb0d78e2b6c5ea93ef379f43",
"assets/assets/crests/az-alkmaar.png": "4ab987a20719ea5883b94cf9758a2aac",
"assets/assets/crests/derby.png": "4d47a2b9a749c1d36701e78986568406",
"assets/assets/crests/hoffenheim.png": "cf0ad0257b87e953252c37f09d062a77",
"assets/assets/crests/getafe.png": "a82ebaad86111188903e326beaba5cfe",
"assets/assets/crests/qpr.png": "d7790a0be915cdc80eb1110767572747",
"assets/assets/crests/swansea.png": "4445fe2563a7a578ce174f9253f600df",
"assets/assets/crests/feyenoord.png": "36b323d9fd71f16b501a812fdf7cfd2f",
"assets/assets/crests/academico-viseu.png": "b83baf457c65614e37930bd657e645d2",
"assets/assets/crests/schalke-04.png": "2518c2bafa833caa8cbc1a1775b85de9",
"assets/assets/crests/arsenal.png": "6cbe804f2e217369f01013d854bd0401",
"assets/assets/crests/angers.png": "6ac2a0e34fe66c69c0eafbcd06fd0ca5",
"assets/assets/crests/wolves.png": "20d962ac8273eeecaa6155d88c615465",
"assets/assets/crests/como.png": "6523528b6598523b65ca63cd0f7d9ea8",
"assets/assets/crests/blackburn.png": "8076b9f29d04146d9750c02b804a88e8",
"assets/assets/crests/porto.png": "d7a232b82f3361d3fc4b3b40c9594bca",
"assets/assets/crests/stoke.png": "65069707fa7d9cd7887d80482a6cba69",
"assets/assets/crests/southampton.png": "aca9addf571f3e112e57d758f52929e2",
"assets/assets/crests/sunderland.png": "d9b60ea2f9184749f83e4557e7473c57",
"assets/assets/crests/atalanta.png": "3127e9dc0f236e85bd9e439a48cbbe59",
"assets/assets/crests/stuttgart.png": "cd93ab5180a03d32831972648e343ed2",
"assets/assets/crests/udinese.png": "fb802ee117e9858afa76e6522f5b78a1",
"assets/assets/crests/middlesbrough.png": "7a2178dd3316b3cffe37c6f627ba4df8",
"assets/assets/crests/lorient.png": "fcca5ef846dacc0b3bb6b608bb7b4033",
"assets/assets/crests/genoa.png": "80cf71607e0ae270fcf513df930b5b02",
"assets/assets/crests/watford.png": "a0575a0e7bdec2da551cef71b38f763a",
"assets/assets/crests/benfica.png": "39088d7123bc642f97abff761cfd2c29",
"assets/assets/crests/heerenveen.png": "a15b118d9532b99e6350f70a53cf2a88",
"assets/assets/crests/hull.png": "5ac37b1c05edc0e90520d79d7990fcd0",
"assets/assets/crests/west-brom.png": "8791e24cf29ec93c475e13ada3ffdeef",
"assets/assets/crests/parma.png": "458636c21caf1622face5c1ed784b6ef",
"assets/assets/crests/paris-sg.png": "e23478bab606f51d08323c239581a4a5",
"assets/assets/crests/man-united.png": "9ce88f912730662a7ae172be3efcaf2b",
"assets/assets/crests/dortmund.png": "69ae0d56f4970c5535fb4c8bef8c5415",
"assets/assets/crests/coventry.png": "fae932810eb4686674d708dd102cc087",
"assets/assets/crests/go-ahead-eagles.png": "6046a799aaa008b2ab6d9dad3ecefb73",
"assets/assets/crests/gil-vicente.png": "38d9596e2979e16c45833bae10abb889",
"assets/assets/crests/moreirense.png": "3be0b0b9def6593298f2e3909f16155b",
"assets/assets/crests/real-madrid.png": "3fe42a7a278cbc478a54943932572536",
"assets/assets/crests/fulham.png": "f15f066583ac5633ddfd13b7722dfcb0",
"assets/shaders/ink_sparkle.frag": "ecc85a2e95f5e9f53123dcaf8cb9b6ce",
"assets/AssetManifest.bin.json": "1ffb8ebbfc6aad2c77c97881665e4418",
"flutter_bootstrap.js": "0ac03420e698550060d56658d01fbae3",
"main.dart.js": "26a19fbe72697158faafe3b890fc7d06"};
// The application shell files that are downloaded before a service worker can
// start.
const CORE = ["main.dart.js",
"index.html",
"flutter_bootstrap.js",
"assets/AssetManifest.bin.json",
"assets/FontManifest.json"];

// During install, the TEMP cache is populated with the application shell files.
self.addEventListener("install", (event) => {
  self.skipWaiting();
  return event.waitUntil(
    caches.open(TEMP).then((cache) => {
      return cache.addAll(
        CORE.map((value) => new Request(value, {'cache': 'reload'})));
    })
  );
});
// During activate, the cache is populated with the temp files downloaded in
// install. If this service worker is upgrading from one with a saved
// MANIFEST, then use this to retain unchanged resource files.
self.addEventListener("activate", function(event) {
  return event.waitUntil(async function() {
    try {
      var contentCache = await caches.open(CACHE_NAME);
      var tempCache = await caches.open(TEMP);
      var manifestCache = await caches.open(MANIFEST);
      var manifest = await manifestCache.match('manifest');
      // When there is no prior manifest, clear the entire cache.
      if (!manifest) {
        await caches.delete(CACHE_NAME);
        contentCache = await caches.open(CACHE_NAME);
        for (var request of await tempCache.keys()) {
          var response = await tempCache.match(request);
          await contentCache.put(request, response);
        }
        await caches.delete(TEMP);
        // Save the manifest to make future upgrades efficient.
        await manifestCache.put('manifest', new Response(JSON.stringify(RESOURCES)));
        // Claim client to enable caching on first launch
        self.clients.claim();
        return;
      }
      var oldManifest = await manifest.json();
      var origin = self.location.origin;
      for (var request of await contentCache.keys()) {
        var key = request.url.substring(origin.length + 1);
        if (key == "") {
          key = "/";
        }
        // If a resource from the old manifest is not in the new cache, or if
        // the MD5 sum has changed, delete it. Otherwise the resource is left
        // in the cache and can be reused by the new service worker.
        if (!RESOURCES[key] || RESOURCES[key] != oldManifest[key]) {
          await contentCache.delete(request);
        }
      }
      // Populate the cache with the app shell TEMP files, potentially overwriting
      // cache files preserved above.
      for (var request of await tempCache.keys()) {
        var response = await tempCache.match(request);
        await contentCache.put(request, response);
      }
      await caches.delete(TEMP);
      // Save the manifest to make future upgrades efficient.
      await manifestCache.put('manifest', new Response(JSON.stringify(RESOURCES)));
      // Claim client to enable caching on first launch
      self.clients.claim();
      return;
    } catch (err) {
      // On an unhandled exception the state of the cache cannot be guaranteed.
      console.error('Failed to upgrade service worker: ' + err);
      await caches.delete(CACHE_NAME);
      await caches.delete(TEMP);
      await caches.delete(MANIFEST);
    }
  }());
});
// The fetch handler redirects requests for RESOURCE files to the service
// worker cache.
self.addEventListener("fetch", (event) => {
  if (event.request.method !== 'GET') {
    return;
  }
  var origin = self.location.origin;
  var key = event.request.url.substring(origin.length + 1);
  // Redirect URLs to the index.html
  if (key.indexOf('?v=') != -1) {
    key = key.split('?v=')[0];
  }
  if (event.request.url == origin || event.request.url.startsWith(origin + '/#') || key == '') {
    key = '/';
  }
  // If the URL is not the RESOURCE list then return to signal that the
  // browser should take over.
  if (!RESOURCES[key]) {
    return;
  }
  // If the URL is the index.html, perform an online-first request.
  if (key == '/') {
    return onlineFirst(event);
  }
  event.respondWith(caches.open(CACHE_NAME)
    .then((cache) =>  {
      return cache.match(event.request).then((response) => {
        // Either respond with the cached resource, or perform a fetch and
        // lazily populate the cache only if the resource was successfully fetched.
        return response || fetch(event.request).then((response) => {
          if (response && Boolean(response.ok)) {
            cache.put(event.request, response.clone());
          }
          return response;
        });
      })
    })
  );
});
self.addEventListener('message', (event) => {
  // SkipWaiting can be used to immediately activate a waiting service worker.
  // This will also require a page refresh triggered by the main worker.
  if (event.data === 'skipWaiting') {
    self.skipWaiting();
    return;
  }
  if (event.data === 'downloadOffline') {
    downloadOffline();
    return;
  }
});
// Download offline will check the RESOURCES for all files not in the cache
// and populate them.
async function downloadOffline() {
  var resources = [];
  var contentCache = await caches.open(CACHE_NAME);
  var currentContent = {};
  for (var request of await contentCache.keys()) {
    var key = request.url.substring(origin.length + 1);
    if (key == "") {
      key = "/";
    }
    currentContent[key] = true;
  }
  for (var resourceKey of Object.keys(RESOURCES)) {
    if (!currentContent[resourceKey]) {
      resources.push(resourceKey);
    }
  }
  return contentCache.addAll(resources);
}
// Attempt to download the resource online before falling back to
// the offline cache.
function onlineFirst(event) {
  return event.respondWith(
    fetch(event.request).then((response) => {
      return caches.open(CACHE_NAME).then((cache) => {
        cache.put(event.request, response.clone());
        return response;
      });
    }).catch((error) => {
      return caches.open(CACHE_NAME).then((cache) => {
        return cache.match(event.request).then((response) => {
          if (response != null) {
            return response;
          }
          throw error;
        });
      });
    })
  );
}
