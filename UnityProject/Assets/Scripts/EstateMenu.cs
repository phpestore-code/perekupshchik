using System;
using UnityEngine;
using UnityEngine.UIElements;

namespace Perekupshchik {
    public sealed class EstateMenu : MonoBehaviour {
        [SerializeField] UIDocument document;
        public event Action<string> Navigate;
        Label balance, player, status;
        VisualElement root;
        static readonly Color Ink = new Color32(244,240,231,255);
        static readonly Color Gold = new Color32(216,182,109,255);
        static readonly Color Surface = new Color32(22,35,56,255);
        void OnEnable() {
            if (document == null) document = GetComponent<UIDocument>();
            if (document == null) return;
            root = document.rootVisualElement;
            root.Clear();
            root.style.backgroundColor = new Color32(11,20,34,255);
            root.style.color = Ink;
            var scroll = new ScrollView();
            scroll.style.flexGrow = 1;
            root.Add(scroll);
            var heading = new Label("ПЕРЕКУПЩИК НЕДВИЖИМОСТИ");
            heading.style.color = Gold;
            heading.style.fontSize = 24;
            heading.style.whiteSpace = WhiteSpace.Normal;
            scroll.Add(heading);
            player = new Label("Гость");
            scroll.Add(player);
            balance = new Label("— ₽");
            balance.style.fontSize = 32;
            balance.style.color = Gold;
            scroll.Add(balance);
            status = new Label("Тестовая версия • сервер не подключён");
            status.style.whiteSpace = WhiteSpace.Normal;
            scroll.Add(status);
            string[,] entries = {{"Вход","login"},{"Недвижимость","market"},{"Мои объекты","homes"},{"Аренда","rental"},{"Работа","work"},{"Банк","bank"},{"Бизнес","business"},{"Аукционы","lots"},{"Районы","battle"},{"Чат","chat"},{"Друзья","friends"},{"Профиль","profile"}};
            var grid = new VisualElement();
            grid.style.flexDirection = FlexDirection.Row;
            grid.style.flexWrap = Wrap.Wrap;
            grid.style.justifyContent = Justify.Center;
            scroll.Add(grid);
            for (int i=0;i<entries.GetLength(0);i++) {
                string route = entries[i,1];
                var button = new Button(() => {
                    if (Navigate != null) Navigate(route);
                    else status.text = "Раздел пока не подключён: " + route;
                }) { text = entries[i,0] };
                button.style.backgroundColor = Surface;
                button.style.color = Ink;
                button.style.minHeight = 112;
                button.style.width = Length.Percent(30);
                button.style.whiteSpace = WhiteSpace.Normal;
                button.style.borderTopLeftRadius = 16;
                button.style.borderTopRightRadius = 16;
                button.style.borderBottomLeftRadius = 16;
                button.style.borderBottomRightRadius = 16;
                button.style.marginTop = 6;
                int[] icons={-1,0,18,2,1,16,7,4,8,-1,6,-1};
                if(icons[i]>=0)EstateArt.Icon(button,icons[i]);
                grid.Add(button);
            }
        }
        public void ShowPlayer(GameState state) {
            if (state == null || balance == null) return;
            player.text = state.nick;
            balance.text = state.cash.ToString("N0", System.Globalization.CultureInfo.GetCultureInfo("ru-RU")) + " ₽";
        }
    }
}
