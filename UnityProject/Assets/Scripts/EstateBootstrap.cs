using UnityEngine;
using UnityEngine.UIElements;
using UnityEngine.SceneManagement;

namespace Perekupshchik {
    public static class EstateBootstrap {
        [RuntimeInitializeOnLoadMethod(RuntimeInitializeLoadType.AfterSceneLoad)]
        static void StartPreview() {
            if (Object.FindAnyObjectByType<EstateMenu>() != null) return;
            var host = new GameObject("Estate Preview");
            host.SetActive(false);
            Object.DontDestroyOnLoad(host);
            var panel = ScriptableObject.CreateInstance<PanelSettings>();
            panel.scaleMode = PanelScaleMode.ScaleWithScreenSize;
            panel.referenceResolution = new Vector2Int(720,1280);
            var doc = host.AddComponent<UIDocument>();
            doc.panelSettings = panel;
            host.AddComponent<EstateMenu>();
            host.AddComponent<EstateController>();
            host.SetActive(true);
        }
    }
}
