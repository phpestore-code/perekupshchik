using System;
using System.Collections;
using UnityEngine;

namespace Perekupshchik {
    [Serializable] public sealed class AuthSession {
        public string access_token;
        public string refresh_token;
        public long expires_at;
        public long expires_in;
    }
    public sealed class EstateAuth {
        readonly EstateApi api;
        public AuthSession Session { get; private set; }
        public EstateAuth(EstateApi api) { this.api = api; }
        [Serializable] sealed class Credentials { public string email; public string password; }
        [Serializable] sealed class Refresh { public string refresh_token; }
        public IEnumerator Login(string email, string password, Action success, Action<string> failure) {
            return api.Post("/auth/v1/token?grant_type=password", JsonUtility.ToJson(new Credentials { email = email.Trim(), password = password }), null, raw => Accept(raw, success, failure), failure);
        }
        public IEnumerator Register(string email, string password, Action<string> success, Action<string> failure) {
            return api.Post("/auth/v1/signup", JsonUtility.ToJson(new Credentials { email = email.Trim(), password = password }), null, raw => {
                var session = JsonUtility.FromJson<AuthSession>(raw);
                if (session != null && !string.IsNullOrEmpty(session.access_token)) Accept(raw, () => success("Регистрация выполнена"), failure);
                else success("Проверьте почту для подтверждения регистрации");
            }, failure);
        }
        public IEnumerator RefreshSession(Action success, Action<string> failure) {
            if (Session == null || string.IsNullOrEmpty(Session.refresh_token)) { failure("Войдите снова"); yield break; }
            yield return api.Post("/auth/v1/token?grant_type=refresh_token", JsonUtility.ToJson(new Refresh { refresh_token = Session.refresh_token }), null, raw => Accept(raw, success, failure), failure);
        }
        void Accept(string raw, Action success, Action<string> failure) {
            AuthSession next;
            try { next = JsonUtility.FromJson<AuthSession>(raw); }
            catch (Exception) { failure("Некорректный ответ сервера"); return; }
            if (next == null || string.IsNullOrEmpty(next.access_token)) { failure("Сессия не получена"); return; }
            if (next.expires_at == 0) next.expires_at = DateTimeOffset.UtcNow.ToUnixTimeSeconds() + next.expires_in;
            Session = next;
            success();
        }
        public void LogoutLocal() { Session = null; }
    }
}
