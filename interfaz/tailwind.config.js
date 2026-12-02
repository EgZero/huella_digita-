// Paleta con significado fijo: cumple = violeta, no cumple = ámbar, ingresa = cian, sale = rosa
export default {
  content: ['./index.html', './src/**/*.{ts,tsx}'],
  theme: { extend: {
    colors: { arena: '#f4f1ea', noche: '#1e1b4b', tinta: '#23212f', gris: '#6b6880', borde: '#e4dfd3',
      cumple: '#6d4adf', falla: '#d9822b', entra: '#0f9fb0', sale: '#d6336c' },
    fontFamily: { sans: ['Manrope', 'system-ui', 'sans-serif'] } } },
  plugins: [],
}
