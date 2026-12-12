
  

  

  // ============================================================
  // Contenuti caricati da Supabase (schema "panariel") invece che
  // da un array scritto a mano. Per aggiungere/rimuovere elementi
  // usa admin.html — questo file non va più toccato per quello.
  // ============================================================
  const SUPABASE_URL = 'https://sail.fabspacelab.com';
  // Proprietario dei contenuti mostrati da questo sito (utente Supabase di Federico).
  const OWNER_ID = '3ece683a-3152-4742-ae94-345ed24abfd7';
  const SUPABASE_ANON_KEY = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJyb2xlIjoiYW5vbiIsImlzcyI6InN1cGFiYXNlIiwiaWF0IjoxNzkyODI4NDEwLCJleHAiOjE5NTA1MDg0MTB9.aZ3sGxa2v3-r4vfr4ZJWSA7NaUuoXuTCmpOHYgbj8bY';

  const sb = supabase.createClient(SUPABASE_URL, SUPABASE_ANON_KEY, {
    db: { schema: 'panariel' },
  });

  const data = { elements: [] };

  // ============================================================
  // Aspetto del sito (font, dimensione testo, colori).
  // Si cambia dall'app personale (scheda Altro > Aspetto del sito):
  // i valori stanno nella tabella panariel.site_settings, chiave "theme".
  // Se la tabella manca o è vuota, il sito usa l'aspetto di sempre.
  // ============================================================
  const THEME_DEFAULT = { headerFont: 'Amatic SC', textFont: 'Amatic SC', bodyFont: 'Courier New', textSize: 60, bg: '#ffffff', fg: '#000000' };
  const GOOGLE_FONTS = ['Amatic SC', 'Just Another Hand', 'Caveat', 'Permanent Marker', 'Special Elite', 'Courier Prime', 'IBM Plex Mono', 'Space Mono', 'Inter', 'Libre Baskerville', 'Playfair Display', 'Cormorant Garamond', 'DM Serif Display', 'Bebas Neue', 'Archivo Black', 'Lora'];
  let theme = Object.assign({}, THEME_DEFAULT);

  function safeFont(name, fallback) {
    return (name === 'Courier New' || GOOGLE_FONTS.includes(name)) ? name : fallback;
  }
  function textFontCss() {
    return "'" + theme.textFont + "', cursive";
  }
  function applyTheme(saved) {
    const t = Object.assign({}, THEME_DEFAULT, saved || {});
    t.headerFont = safeFont(t.headerFont, THEME_DEFAULT.headerFont);
    t.textFont = safeFont(t.textFont, THEME_DEFAULT.textFont);
    t.bodyFont = safeFont(t.bodyFont, THEME_DEFAULT.bodyFont);
    t.textSize = Math.min(120, Math.max(24, parseInt(t.textSize, 10) || THEME_DEFAULT.textSize));
    if (!/^#[0-9a-fA-F]{6}$/.test(t.bg)) t.bg = THEME_DEFAULT.bg;
    if (!/^#[0-9a-fA-F]{6}$/.test(t.fg)) t.fg = THEME_DEFAULT.fg;
    theme = t;

    const families = [...new Set([t.headerFont, t.textFont, t.bodyFont])].filter((f) => GOOGLE_FONTS.includes(f));
    if (families.length) {
      const link = document.createElement('link');
      link.rel = 'stylesheet';
      link.href = 'https://fonts.googleapis.com/css2?' + families.map((f) => 'family=' + f.replace(/ /g, '+')).join('&') + '&display=swap';
      document.head.appendChild(link);
    }
    const css = 'body{font-family:\'' + t.bodyFont + '\',monospace;background-color:' + t.bg + ';color:' + t.fg + '}' +
      '.header{font-family:\'' + t.headerFont + '\',sans-serif}' +
      '.header-container{background-color:' + t.bg + '}';
    let st = document.getElementById('themeStyle');
    if (!st) { st = document.createElement('style'); st.id = 'themeStyle'; document.head.appendChild(st); }
    st.textContent = css;
  }
  let loadedElements = JSON.parse(localStorage.getItem('loadedElements') || '[]');
  let remainingElements = [];

  // Promessa condivisa: si avvia subito al caricamento dello script,
  // e va "attesa" ovunque serva leggere data.elements per la prima volta.
  const dataReady = (async () => {
    try {
      const { data: th } = await sb.from('site_settings').select('value').eq('user_id', OWNER_ID).eq('key', 'theme').maybeSingle();
      if (th && th.value) applyTheme(th.value);
    } catch (e) { /* tabella assente: aspetto di default */ }
    // Gli elementi "da completare" (todo) non si mostrano sul sito finché non sono completati.
    let { data: rows, error } = await sb.from('elements').select('id, type, content').eq('user_id', OWNER_ID).eq('todo', false);
    if (error) {
      // colonna "todo" non ancora presente: carico tutto come prima
      ({ data: rows, error } = await sb.from('elements').select('id, type, content').eq('user_id', OWNER_ID));
    }
    if (error) {
      console.error('Errore nel caricamento dei contenuti da Supabase:', error);
      return;
    }
    data.elements = rows || [];
    remainingElements = shuffleArray(data.elements.filter(element => !loadedElements.includes(element.id)));
  })();

  function loadRandomElement() {
    if (data.elements.length === 0) {
      // Dati non ancora arrivati (o nessun contenuto in tabella): niente da mostrare per ora.
      return;
    }

    if (remainingElements.length === 0) {
      loadedElements = [];
      remainingElements = shuffleArray(data.elements.slice());
    }
  
    const randomElement = remainingElements.pop();
  
    // Display the element on the webpage
    const elementContainer = document.getElementById('elementContainer');
    const elementDiv = document.createElement('div');



  if (randomElement.type === 'text') {
    const textContent = randomElement.content;
    const font = textFontCss();
    const fontSize = theme.textSize + 'px';
    elementDiv.innerHTML = `<p class="text-container" style="font-family: ${font}; font-size: ${fontSize};">${textContent}</p>`;
  } 
  
  else if (randomElement.type === 'video') {
    const videoURL = randomElement.content;
    elementDiv.innerHTML = `
    <div style="display: flex; justify-content: center;">
    <iframe class="video-iframe" src="${videoURL}" frameborder="0" allow="autoplay; encrypted-media" allowfullscreen></iframe>
  </div>
    `;
  } 
    
  else if (randomElement.type === 'image') {
    const imageURL = randomElement.content;
    elementDiv.innerHTML = `<img class="responsive-image" src="${imageURL}" alt="Element Image">`;
  } 
  
  else if (randomElement.type === 'playlist') {
    const playlistID = randomElement.content;
    const playlistIframe = document.createElement('iframe');
    playlistIframe.classList.add('playlist-iframe');
    playlistIframe.src = `https://open.spotify.com/embed/playlist/${playlistID}`;
    playlistIframe.frameborder = '0px';
    playlistIframe.allowtransparency = 'true';
    elementDiv.appendChild(playlistIframe);
  }
  
  else if (randomElement.type === 'text-video') {
    const textContent = randomElement.content[0];
    const font = textFontCss();
    const fontSize = theme.textSize + 'px';
    const videoURL = randomElement.content[1];
    elementDiv.innerHTML = `
      <p class="text-container" style="font-family: ${font}; font-size: ${fontSize};">${textContent}</p>
      <div style="display: flex; justify-content: center;">
      <iframe class="video-iframe" src="${videoURL}" frameborder="0" allow="autoplay; encrypted-media" allowfullscreen></iframe>
    </div>
    `;
  } 
  
  else if (randomElement.type === 'text-image') {
    const textContent = randomElement.content[0];
    const font = textFontCss();
    const fontSize = theme.textSize + 'px';
    const imageURL = randomElement.content[1];
    elementDiv.innerHTML = `
    <p class="text-container" style="font-family: ${font}; font-size: ${fontSize};">${textContent}</p>
    <div style="display: flex; justify-content: center;">
      <img class="responsive-image" src="${imageURL}" alt="Element Image">
    </div>
    `;
  } 
  
  else if (randomElement.type === 'text-playlist') {
    const textContent = randomElement.content[0];
    const font = textFontCss();
    const fontSize = theme.textSize + 'px';
    const playlistID = randomElement.content[1];
  
    elementDiv.innerHTML = `
      <p class="text-container" style="font-family: ${font}; font-size: ${fontSize};">${textContent}</p>
      <div style="display: flex; justify-content: center;">
        <iframe class="playlist-iframe" src="https://open.spotify.com/embed/playlist/${playlistID}" frameborder="0px" allowtransparency="true"></iframe>
      </div>
    `;
  } 

  else if (randomElement.type === 'spotify-song') {
    const songID = randomElement.content;
    elementDiv.innerHTML = `
    <div style="display: flex; justify-content: center;">
    <iframe class="spotify-song-iframe" src="https://open.spotify.com/embed/track/${songID}" width="1800" height="200" frameborder="0" allowtransparency="true"></iframe>
  </div>
    `;
  }
 
  
  else if (randomElement.type === 'text-spotify-song') {
    const textContent = randomElement.content[0];
    const font = textFontCss();
    const fontSize = theme.textSize + 'px';
    const songID = randomElement.content[1];
    elementDiv.innerHTML = `
      <p class="text-container" style="font-family: ${font}; font-size: ${fontSize};">${textContent}</p>
      <div style="display: flex; justify-content: center;">
      <iframe class="spotify-song-iframe" src="https://open.spotify.com/embed/track/${songID}" width="1800" height="200" frameborder="0" allowtransparency="true"></iframe>
    </div>
    `;

   
  }

  else if (randomElement.type === 'streetview') {
    const streetviewURL = randomElement.content;
    elementDiv.innerHTML = `
      <iframe class="streetview-iframe" src="${streetviewURL}" frameborder="0" allowfullscreen></iframe>
    `;
  }

  else if (randomElement.type === 'text-streetview') {
    const textContent = randomElement.content[0];
    const font = textFontCss();
    const fontSize = theme.textSize + 'px';
    const streetviewURL = randomElement.content[1];

    elementDiv.innerHTML = `
    <p class="text-container" style="font-family: ${font}; font-size: ${fontSize};">${textContent}</p>
      <iframe class="streetview-iframe" src="${streetviewURL}" frameborder="0" allowfullscreen></iframe>
    `;

  }



  elementContainer.innerHTML = '';
  elementContainer.appendChild(elementDiv);
  

  // Mark the element as loaded by adding its ID to the 'loadedElements' array
  loadedElements.push(randomElement.id);
  localStorage.setItem('loadedElements', JSON.stringify(loadedElements));
}

function shuffleArray(array) {
  const newArray = array.slice();
  for (let i = newArray.length - 1; i > 0; i--) {
    const j = Math.floor(Math.random() * (i + 1));
    [newArray[i], newArray[j]] = [newArray[j], newArray[i]];
  }
  return newArray;
}

function shakeImage() {
  const image = document.getElementById('image');
  image.classList.add('shaking');

  image.addEventListener('animationend', reloadPage);
}

function reloadPage() {
  sessionStorage.setItem('visitedBefore', 'true');
  sessionStorage.setItem('scrollPosition', window.pageYOffset); // Save the scroll position
  location.reload();
}

function startExploring() {
  const welcomeImage = document.getElementById('welcomeImage');
  welcomeImage.classList.add('shaking');

  welcomeImage.addEventListener('animationend', () => {
    welcomeImage.classList.remove('shaking');
    document.getElementById('welcomePage').style.display = 'none';
    document.getElementById('contentPage').style.display = 'block';

    dataReady.then(() => {
      loadRandomElement();
    });

    // Scroll to the content
    const contentPage = document.getElementById('contentPage');
    contentPage.scrollIntoView({ behavior: 'smooth' });
  }, { once: true });
}

document.addEventListener('DOMContentLoaded', async () => {
  const visitedBefore = sessionStorage.getItem('visitedBefore');
  const scrollPosition = sessionStorage.getItem('scrollPosition'); // Retrieve the scroll position

  if (!visitedBefore) {
    document.getElementById('welcomePage').style.display = 'block';
    document.getElementById('contentPage').style.display = 'none';
  } else {
    document.getElementById('welcomePage').style.display = 'none';
    document.getElementById('contentPage').style.display = 'block';
    await dataReady;
    loadRandomElement();
  }

  const contentHeader = document.querySelector('#contentPage .header');
  const headerContainer = document.querySelector('.header-container');
  const headerWidth = contentHeader.offsetWidth;

  let isHeaderFixed = false;
  let prevScrollPos = scrollPosition || window.pageYOffset; // Set the previous scroll position

  function adjustContainerMargin() {
    const imageHeight = document.getElementById('image').offsetHeight;
    const container = document.querySelector('.container');
    container.style.marginBottom = imageHeight + 'px';
  }
  // Nota: la vecchia riga `window.addEventListener('scroll', handleScroll)` è stata
  // rimossa — `handleScroll` non era mai definito da nessuna parte nel file originale,
  // quindi qui lo script andava già in errore silenziosamente (ecco perché
  // c'era una chiamata duplicata a loadRandomElement() subito dopo, come workaround).
});



document.addEventListener('DOMContentLoaded', function() {
  const textContainer = document.getElementById('textContainer');
  const customFont = new FontFace('CustomFont', 'url(https://fonts.googleapis.com/css2?family=Amatic+SC&family=Just+Another+Hand&display=swap) format("woff2")');

  customFont.load().then(function(loadedFont) {
    document.fonts.add(loadedFont);
    textContainer.style.display = 'block';
  });
});

