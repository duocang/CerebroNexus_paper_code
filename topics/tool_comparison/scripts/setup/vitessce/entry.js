import React from 'react';
import { createRoot } from 'react-dom/client';
import { Vitessce } from 'vitessce';
window.mountVitessce = (config, el, height) =>
  createRoot(el).render(React.createElement(Vitessce, { config, height, theme: 'light' }));
