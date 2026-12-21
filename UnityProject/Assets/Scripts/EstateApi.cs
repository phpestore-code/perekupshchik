using System;
using System.Collections;
using System.Text;
using UnityEngine;
using UnityEngine.Networking;

namespace Perekupshchik {
    public sealed class EstateApi {
        readonly string endpoint, key;
        public EstateApi(string endpoint, string key) {
            if (!Uri.TryCreate(endpoint, UriKind.Absolute, out var uri) || uri.Scheme != "https")
                throw new ArgumentException("HTTPS test endpoint required");
            if (uri.Host.Equals("nvahcfpicvkuabkcxqvt.supabase.co", StringComparison.OrdinalIgnoreCase))
                throw new ArgumentException("Production backend is disabled in migration builds");
            this.endpoint = endpoint.TrimEnd('/');
            this.key = key;
        }
        public IEnumerator Post(string path, string json, string token, Action<string> success, Action<string> failure) {
            using (var request = new UnityWebRequest(endpoint + path, "POST")) {
                request.uploadHandler = new UploadHandlerRaw(Encoding.UTF8.GetBytes(json));
                request.downloadHandler = new DownloadHandlerBuffer();
                request.SetRequestHeader("Content-Type", "application/json");
                request.SetRequestHeader("apikey", key);
                if (!string.IsNullOrEmpty(token)) request.SetRequestHeader("Authorization", "Bearer " + token);
                request.timeout = 16;
                yield return request.SendWebRequest();
                if (request.result == UnityWebRequest.Result.Success) success?.Invoke(request.downloadHandler.text);
                else failure?.Invoke("HTTP " + request.responseCode);
            }
        }
        public IEnumerator World(string operation, string argsJson, string token, Action<string> success, Action<string> failure) {
            return Post("/rest/v1/rpc/estate_world", "{\"op\":" + JsonUtility.ToJson(new Operation { op = operation }).Substring(6).TrimEnd('}') + ",\"args\":" + argsJson + "}", token, success, failure);
        }
        [Serializable] sealed class Operation { public string op; }
    }
}
