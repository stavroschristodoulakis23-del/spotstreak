// Everything the screen needs from a server. Today it answers with sample people.
// When the database is ready, only this file changes.
const api = {
  gym: 'PowerHouse Gym',
  async offers() {
    return [
      { id: 'george', name: 'George', spots: 38, together: 4 },
      { id: 'maria', name: 'Maria', spots: 21, together: 3 },
      { id: 'alex', name: 'Alex', spots: 16, together: 1 },
      { id: 'elena', name: 'Elena', spots: 9, together: 1 },
      { id: 'nick', name: 'Nick', spots: 0, together: 0 },
      { id: 'dora', name: 'Dora', spots: 12, together: 1 },
      { id: 'stavros', name: 'Stavros', spots: 27, together: 1 },
      { id: 'nina', name: 'Nina', spots: 5, together: 1 },
    ];
  },
  async setLive(on) { return on; },
  // Resolves true for "Let's go", false when the other person is mid-set.
  ask(id) { return new Promise(r => setTimeout(() => r(id !== 'alex'), 2600)); },
  confirm() { return new Promise(r => setTimeout(r, 1500)); },
};
