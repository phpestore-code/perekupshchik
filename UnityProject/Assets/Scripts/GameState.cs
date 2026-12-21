using System;
namespace Perekupshchik {
    [Serializable]
    public sealed class GameState {
        public long cash;
        public int jobs;
        public string nick;
        public int avatar;
    }
}
