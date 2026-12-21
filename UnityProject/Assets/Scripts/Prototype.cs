using UnityEngine;
namespace Perekupshchik {
public class Prototype : MonoBehaviour {
    private int cash = 1000000;
    private int properties;
    private const int Price = 250000;
    private const int Sale = 275000;
    [RuntimeInitializeOnLoadMethod(RuntimeInitializeLoadType.AfterSceneLoad)]
    static void Boot() {
        if (Object.FindObjectOfType<Prototype>() == null)
            new GameObject("Real Estate Prototype").AddComponent<Prototype>();
    }
    void OnGUI() {
        float scale = Mathf.Min(Screen.width / 400f, Screen.height / 650f);
        GUI.matrix = Matrix4x4.TRS(new Vector3((Screen.width-400*scale)/2, (Screen.height-650*scale)/2,0), Quaternion.identity, new Vector3(scale,scale,1));
        GUILayout.BeginArea(new Rect(20,30,360,590), GUI.skin.box);
        GUILayout.Label("Перекупщик недвижимости — прототип Unity");
        GUILayout.Space(20);
        GUILayout.Label("Баланс: " + cash.ToString("N0") + " ₽");
        GUILayout.Label("Объекты: " + properties);
        GUI.enabled = cash >= Price;
        if (GUILayout.Button("Купить квартиру: 250 000 ₽", GUILayout.Height(60))) { cash -= Price; properties++; }
        GUI.enabled = properties > 0;
        if (GUILayout.Button("Продать квартиру: 275 000 ₽", GUILayout.Height(60))) { properties--; cash += Sale; }
        GUI.enabled = true;
        GUILayout.Label("Тестовая экономика. Без подключения к серверу.");
        GUILayout.EndArea();
    }
}
}
