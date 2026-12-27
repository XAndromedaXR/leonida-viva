// Leonida Motor - peca nativa do Leonida Viva (plugin do VISE).
//  1) Carros: cria carros que pertencem ao mod. Os criados pelo caminho comum do VISE nascem sem dono e nunca mais
//     somem; o jogo aceita so cerca de 100 coisas de script e, com o limite cheio, para de criar tudo.
//  2) Volante: o jogo escuta um controle so. Aqui os botoes do volante entram junto com os do controle, e as rodas,
//     o acelerador e o freio vao direto para o carro, sem a suavizacao que o jogo faz para o controle.
//  3) Dados do mod: guarda uma segunda copia do que o mod lembra (corpo, calendario, clima) e conserta, ao abrir o jogo,
//     o arquivo que ficou em branco numa queda de luz.
// So funciona na versao do jogo para a qual foi feito; em qualquer duvida ele se desliga e o jogo segue normal.
#define WIN32_LEAN_AND_MEAN
#define NOMINMAX
#include <windows.h>
#include <intrin.h>
#include <algorithm>
#include <atomic>
#include <cmath>
#include <cstdarg>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <string>
#include <vector>
#include "vise_abi.h"

#define VERSAO "1.0.2"

namespace {

// ------------------------------------------------------------------------------------------------ apoio
const vise_host* H = nullptr;
uintptr_t g_base = 0;          // onde o jogo esta na memoria
double g_agora = 0;            // segundos desde que ligou
HMODULE g_eu = nullptr;

vise_sv sv(const char* s) { return {s, std::strlen(s)}; }
void registrar(int nivel, const char* fmt, ...) {
    char b[400];
    int n = std::snprintf(b, sizeof b, "[LeonidaMotor] ");
    va_list a;
    va_start(a, fmt);
    std::vsnprintf(b + n, sizeof b - n, fmt, a);
    va_end(a);
    if (H) H->log(H->ctx, nivel, sv(b));
}
#define LOG(...) registrar(2, __VA_ARGS__)
#define AVISO(...) registrar(3, __VA_ARGS__)

// leitura conferida: nunca derruba o jogo
bool ler(uintptr_t a, void* o, size_t n) {
    if (a < 0x10000 || a > 0x7FFFFFFFFFFFull - n) return false;
    SIZE_T g = 0;
    return ReadProcessMemory(GetCurrentProcess(), reinterpret_cast<const void*>(a), o, n, &g) && g == n;
}
template <class T> bool ler(uintptr_t a, T& v) { return ler(a, &v, sizeof(T)); }
bool executavel(uintptr_t a) {
    MEMORY_BASIC_INFORMATION m{};
    if (!VirtualQuery(reinterpret_cast<const void*>(a), &m, sizeof m) || m.State != MEM_COMMIT) return false;
    return (m.Protect & (PAGE_EXECUTE | PAGE_EXECUTE_READ | PAGE_EXECUTE_READWRITE | PAGE_EXECUTE_WRITECOPY)) != 0;
}

struct Ref { uint64_t a = 0, b = 0; bool tem() const { return a || b; } bool operator==(const Ref& o) const { return a == o.a && b == o.b; } };

struct Chamada {
    vise_native_ctx c{};
    Chamada& u(uint64_t v) { c.args[c.arg_count++] = v; return *this; }
    Chamada& f(float v) { uint32_t b; std::memcpy(&b, &v, 4); return u(b); }
    Chamada& r(const Ref& h) { return u(h.a).u(h.b); }
    Chamada& v3(float x, float y, float z) {
        uint32_t p[3]; std::memcpy(&p[0], &x, 4); std::memcpy(&p[1], &y, 4); std::memcpy(&p[2], &z, 4);
        return u(static_cast<uint64_t>(p[0]) | (static_cast<uint64_t>(p[1]) << 32)).u(p[2]);
    }
    bool ir(uint64_t cmd) { c.size = sizeof c; c.flags = 0; c.return_count = 0; return H->invoke_native(H->ctx, cmd, &c) == 0; }
    bool sim() const { return (c.returns[0] & 0xFFFFFFFFull) != 0; }
    Ref ref() const { return {c.returns[0], c.returns[1]}; }
    float num() const { float v; uint32_t b = static_cast<uint32_t>(c.returns[0]); std::memcpy(&v, &b, 4); return v; }
    void tres(float o[3]) const {
        uint32_t p[3] = {static_cast<uint32_t>(c.returns[0]), static_cast<uint32_t>(c.returns[0] >> 32), static_cast<uint32_t>(c.returns[1])};
        std::memcpy(o, p, 12);
    }
};
namespace cmd {
constexpr uint64_t PEDIR_MODELO = 0x9DB903CF05D701C5, TEM_MODELO = 0x622A2E49ED7C4747, LARGAR_MODELO = 0xD742B065B5269106;
constexpr uint64_t CRIAR_CARRO = 0xE964952958DEF7B3, APAGAR_CARRO = 0x73B58F071DF56F62, DE_MISSAO = 0xF7D1A79123E63D77;
constexpr uint64_t EXISTE = 0xD1F0E9882BD42914, MODELO = 0x6DEF2C9A2589560C, VELOCIDADE = 0x27306B56B7FA2D4E, RUMO = 0x91D0AAF83DCF226A;
constexpr uint64_t EU = 0x6471F11FF69D8A77, EM_CARRO = 0xE2DA35F466854298, MEU_CARRO = 0xE5D157829F6B52FE, BANCO = 0x8F49AC9944BF22DD;
constexpr uint64_t ENTRADA = 0x67ECBD982B3D09A5, AVIAO = 0x535078529427C5E3, HELI = 0xB9874E62FB539C94, TREM = 0x3E120E8B03F73707;
}

// um valor de um JSON simples ({"chave":valor,...})
const char* achar_chave(const std::string& s, const char* k) {
    std::string q = std::string("\"") + k + "\"";
    size_t p = s.find(q);
    if (p == std::string::npos) return nullptr;
    p += q.size();
    while (p < s.size() && (s[p] == ' ' || s[p] == ':')) ++p;
    return p < s.size() ? s.c_str() + p : nullptr;
}
bool jnum(const std::string& s, const char* k, double& o) {
    const char* p = achar_chave(s, k);
    if (!p) return false;
    char* fim = nullptr;
    double v = std::strtod(p, &fim);
    if (fim == p || !std::isfinite(v)) return false;
    o = v;
    return true;
}
bool jtexto(const std::string& s, const char* k, std::string& o) {
    const char* p = achar_chave(s, k);
    if (!p || *p != '"') return false;
    const char* f = std::strchr(++p, '"');
    if (!f || f - p > 200) return false;
    o.assign(p, f);
    return true;
}
void avisar(const char* nome, const std::string& json) { H->emit_event(H->ctx, sv(nome), {json.data(), json.size()}, 0); }

// ------------------------------------------------------------------------------------------------ a segunda copia dos dados
// O VISE guarda o que o mod lembra em scripts\.data\leonida_*.json. Se a luz cai logo depois de uma gravacao, o Windows pode
// deixar o arquivo em branco, e o VISE nao le nem grava mais nele, em todas as vezes seguintes. Por isso cada arquivo tem
// uma copia, escrita ate o fim no disco a cada 5 minutos e ao fechar o jogo. Ao abrir, antes dos scripts, o que estiver em
// branco volta da copia; sem copia, sai do caminho para o mod recomecar. So mexe nos arquivos leonida_*.json.
std::wstring g_dados;                              // ...\scripts\.data\ (vazio = nao achou a pasta)
const wchar_t* const COPIAS = L"leonida_copias\\";
HANDLE g_copiador = nullptr, g_parar = nullptr;

bool ler_arquivo(const std::wstring& p, std::string& o) {
    HANDLE f = CreateFileW(p.c_str(), GENERIC_READ, FILE_SHARE_READ | FILE_SHARE_WRITE | FILE_SHARE_DELETE, nullptr, OPEN_EXISTING, FILE_ATTRIBUTE_NORMAL, nullptr);
    if (f == INVALID_HANDLE_VALUE) return false;
    LARGE_INTEGER t{};
    bool ok = GetFileSizeEx(f, &t) && t.QuadPart <= 1 << 20;
    if (ok) {
        o.assign(static_cast<size_t>(t.QuadPart), '\0');
        DWORD n = 0;
        ok = o.empty() || (ReadFile(f, o.data(), static_cast<DWORD>(o.size()), &n, nullptr) && n == o.size());
    }
    CloseHandle(f);
    return ok;
}
bool gravar_arquivo(const std::wstring& p, const std::string& s) {  // ou fica inteiro, ou fica como estava
    const std::wstring novo = p + L".novo";
    HANDLE f = CreateFileW(novo.c_str(), GENERIC_WRITE, 0, nullptr, CREATE_ALWAYS, FILE_ATTRIBUTE_NORMAL | FILE_FLAG_WRITE_THROUGH, nullptr);
    if (f == INVALID_HANDLE_VALUE) return false;
    DWORD n = 0;
    const bool ok = WriteFile(f, s.data(), static_cast<DWORD>(s.size()), &n, nullptr) && n == s.size() && FlushFileBuffers(f);
    CloseHandle(f);
    if (ok && MoveFileExW(novo.c_str(), p.c_str(), MOVEFILE_REPLACE_EXISTING | MOVEFILE_WRITE_THROUGH)) return true;
    DeleteFileW(novo.c_str());
    return false;
}
bool inteiro(const std::string& s) {               // de { a }, sem nenhum zero no meio
    const size_t a = s.find_first_not_of(" \t\r\n"), b = s.find_last_not_of(" \t\r\n");
    return a != std::string::npos && s[a] == '{' && s[b] == '}' && s.find('\0') == std::string::npos;
}
std::vector<std::wstring> nossos_dados() {
    std::vector<std::wstring> l;
    WIN32_FIND_DATAW d{};
    HANDLE b = FindFirstFileW((g_dados + L"leonida_*.json").c_str(), &d);
    if (b == INVALID_HANDLE_VALUE) return l;
    do {
        const std::wstring n = d.cFileName;
        if (!(d.dwFileAttributes & FILE_ATTRIBUTE_DIRECTORY) && n.size() > 5 && n.compare(n.size() - 5, 5, L".json") == 0 && l.size() < 64) l.push_back(n);
    } while (FindNextFileW(b, &d));
    FindClose(b);
    return l;
}
void consertar_dados() {
    for (const std::wstring& n : nossos_dados()) {
        std::string s, c;
        if (!ler_arquivo(g_dados + n, s) || inteiro(s)) continue;
        std::string nome;
        for (wchar_t w : n) nome += w < 128 ? static_cast<char>(w) : '?';
        if (ler_arquivo(g_dados + COPIAS + n, c) && inteiro(c) && gravar_arquivo(g_dados + n, c)) AVISO("%s estava em branco (queda de luz?): voltou da segunda copia", nome.c_str());
        else if (MoveFileExW((g_dados + n).c_str(), (g_dados + n + L".estragado").c_str(), MOVEFILE_REPLACE_EXISTING)) AVISO("%s estava em branco e sem copia: comeca de novo", nome.c_str());
    }
}
void copiar_dados() {
    CreateDirectoryW((g_dados + COPIAS).c_str(), nullptr);
    for (const std::wstring& n : nossos_dados()) {
        std::string s, c;
        if (!ler_arquivo(g_dados + n, s) || !inteiro(s)) continue;
        if (ler_arquivo(g_dados + COPIAS + n, c) && c == s) continue;
        gravar_arquivo(g_dados + COPIAS + n, s);
    }
}
DWORD WINAPI copiador(LPVOID) {
    DWORD espera = 60000;
    while (WaitForSingleObject(g_parar, espera) == WAIT_TIMEOUT) {
        try { copiar_dados(); } catch (...) {}
        espera = 300000;
    }
    return 0;
}
void ligar_dados() {
    wchar_t p[MAX_PATH]{};
    const DWORD n = GetModuleFileNameW(g_eu, p, MAX_PATH);
    if (n == 0 || n >= MAX_PATH) return;
    std::wstring d(p, n);
    for (int k = 0; k < 2; ++k) { const size_t b = d.find_last_of(L'\\'); if (b == std::wstring::npos) return; d.resize(b); }
    d += L"\\scripts\\.data\\";
    const DWORD a = GetFileAttributesW(d.c_str());
    if (a == INVALID_FILE_ATTRIBUTES || !(a & FILE_ATTRIBUTE_DIRECTORY)) return;     // primeira vez: ainda nao ha o que guardar
    g_dados = d;
    consertar_dados();
    g_parar = CreateEventW(nullptr, TRUE, FALSE, nullptr);
    if (g_parar) g_copiador = CreateThread(nullptr, 0, &copiador, nullptr, 0, nullptr);
}
void desligar_dados() {
    if (g_parar) SetEvent(g_parar);
    if (g_copiador) { WaitForSingleObject(g_copiador, 3000); CloseHandle(g_copiador); g_copiador = nullptr; }
    if (g_parar) { CloseHandle(g_parar); g_parar = nullptr; }
    if (!g_dados.empty()) { try { copiar_dados(); } catch (...) {} g_dados.clear(); }
}

// ------------------------------------------------------------------------------------------------ carros com dono
// Versao do jogo 1.0.2.1. Enderecos relativos ao comeco do jogo na memoria.
constexpr uintptr_t R_PRENDER = 0x0381A110, R_SOLTAR = 0x0205D410, R_TLS = 0x06E08B2C;
constexpr uint64_t TIPO_CARRO = 0xB160382E3F59FF92;
bool g_carros = false;         // esta versao do jogo e a conhecida

typedef void (*fn_pino)(void*, void*);
typedef uintptr_t (*fn_programa)(uintptr_t);
bool seh_pino(uintptr_t f, uint64_t* pino, uintptr_t tarefa) {
    __try { reinterpret_cast<fn_pino>(f)(pino, reinterpret_cast<void*>(tarefa)); return true; }
    __except (EXCEPTION_EXECUTE_HANDLER) { return false; }
}
uintptr_t seh_programa(uintptr_t f, uintptr_t ctx) {
    __try { return reinterpret_cast<fn_programa>(f)(ctx); }
    __except (EXCEPTION_EXECUTE_HANDLER) { return 0; }
}
bool seh_gravar(uintptr_t a, uint64_t v) {
    __try { *reinterpret_cast<volatile uint64_t*>(a) = v; return true; }
    __except (EXCEPTION_EXECUTE_HANDLER) { return false; }
}

// O jogo guarda a memoria da linha num "espaco" cujo numero o launcher troca; ele aparece escrito numa instrucao.
int espaco() {
    static int achado = -2;
    if (achado != -2) return achado;
    uint8_t b[9]{};
    if (!ler(g_base + R_PRENDER + 0xDC, b, 9)) return -1;
    static const uint8_t DIRETO[9] = {0x65, 0x48, 0x8B, 0x04, 0x25, 0x58, 0, 0, 0};
    if (b[0] == 0xE8 && b[5] == 0x0F && b[6] == 0x1F && b[7] == 0x40 && b[8] == 0) {
        int32_t d; std::memcpy(&d, b + 1, 4);
        uint8_t t[17]{};
        if (ler(g_base + R_PRENDER + 0xDC + 5 + d, t, 17) && std::memcmp(t, DIRETO, 9) == 0 && t[9] == 0x48 && t[10] == 0x8D && t[11] == 0x80 && t[16] == 0xC3) {
            int32_t desl; std::memcpy(&desl, t + 12, 4);
            if (desl >= 0 && desl % 8 == 0 && desl / 8 < 128) return achado = desl / 8;
        }
        return achado = -1;
    }
    if (std::memcmp(b, DIRETO, 9) == 0) {
        uint32_t n = 0;
        if (ler(g_base + R_TLS, n) && n < 128) return achado = static_cast<int>(n);
    }
    return achado = -1;
}
uintptr_t bloco_da_linha() {
    const int e = espaco();
    if (e < 0) return 0;
    uintptr_t b = 0;
    return ler(__readgsqword(0x58) + static_cast<uintptr_t>(e) * 8, b) ? b : 0;
}
bool parece_programa(uintptr_t p) {
    uint32_t n = 0;
    uintptr_t t = 0;
    uint8_t x[24];
    return p >= 0x10000 && ler(p + 0x144, n) && n > 0 && n <= 512 && ler(p + 0x148, t) && t >= 0x10000 && ler(t, x, 24);
}
uintptr_t funcao_do_programa(uintptr_t ctx) {
    uintptr_t vt = 0, f = 0, q[2]{};
    if (!ler(ctx, vt) || vt < g_base || !ler(vt + 0x20, f) || f < g_base || !executavel(f)) return 0;
    if (!ler(ctx + 0x40, q) || q[1] < q[0] || (q[0] & 7) || q[1] - q[0] > 64 * 0x1000 || (q[1] - q[0]) % 0x38) return 0;
    return f;
}
uintptr_t contexto() {
    const uintptr_t b = bloco_da_linha();
    uintptr_t c = 0;
    return b && ler(b + 0x1478, c) && c >= 0x10000 ? c : 0;
}
uintptr_t programa_atual(uintptr_t ctx) {
    const uintptr_t f = ctx ? funcao_do_programa(ctx) : 0;
    const uintptr_t p = f ? seh_programa(f, ctx) : 0;
    uint32_t n = 0;
    return parece_programa(p) && ler(p + 0x144, n) && n <= 64 ? p : 0;
}
// numero do tipo "carro" dentro de um programa do jogo (0 = esse programa nao conhece carros)
uint32_t numero_do_tipo(uintptr_t prog) {
    struct Sabe { uintptr_t p; uint32_t n; };
    static std::vector<Sabe> sabe;
    for (const Sabe& s : sabe) if (s.p == prog) return s.n;
    uintptr_t tab = 0;
    uint32_t qtd = 0, achado = 0;
    if (!ler(prog + 0x148, tab) || !ler(prog + 0x144, qtd) || qtd == 0 || qtd > 64) return 0;
    std::vector<uint8_t> buf(128 * 136);
    for (uint32_t i = 0; i < qtd && !achado; ++i) {
        struct { uintptr_t mod; uint64_t x; uint32_t de, ate; } e{};
        uintptr_t regs = 0;
        if (!ler(tab + i * 24ull, &e, 24) || e.mod < 0x10000 || e.ate <= e.de || e.ate - e.de > 200000 || !ler(e.mod + 0x30, regs) || regs < 0x10000) continue;
        for (uint32_t k = e.de; k < e.ate && !achado; k += 128) {
            const uint32_t n = std::min<uint32_t>(128, e.ate - k);
            if (!ler(regs + static_cast<uintptr_t>(k - e.de) * 136, buf.data(), n * 136ull)) break;
            for (uint32_t t = 0; t < n; ++t) {
                uint64_t h; std::memcpy(&h, buf.data() + t * 136ull + 0x10, 8);
                if (h == TIPO_CARRO) { achado = k + t; break; }
            }
        }
    }
    if (sabe.size() > 200) sabe.clear();
    sabe.push_back({prog, achado});
    return achado;
}
// Se o programa da nossa linha nao conhece carros, empresta-se outro que ele usa, so durante a chamada.
uintptr_t quem_empresta(uintptr_t prog) {
    static uintptr_t de = 0, para = 0;
    if (de == prog) return para;
    std::vector<uintptr_t> vistos{prog}, fila{prog};
    uintptr_t achado = 0;
    for (size_t q = 0; q < fila.size() && q < 64 && !achado; ++q) {
        uintptr_t tab = 0;
        uint32_t n = 0;
        if (!ler(fila[q] + 0x148, tab) || !ler(fila[q] + 0x144, n)) continue;
        for (uint32_t i = 0; i < std::min<uint32_t>(n, 512) && !achado; ++i) {
            uintptr_t im = 0;
            if (!ler(tab + i * 24ull, im) || im < 0x10000 || std::find(vistos.begin(), vistos.end(), im) != vistos.end() || !parece_programa(im)) continue;
            vistos.push_back(im);
            if (numero_do_tipo(im)) achado = im; else fila.push_back(im);
        }
    }
    for (uintptr_t c : {uintptr_t(0x550000000), uintptr_t(0x548000000)})
        if (!achado && c != prog && parece_programa(c) && numero_do_tipo(c)) achado = c;
    de = prog;
    para = achado;
    return achado;
}
struct Emprestimo {
    uintptr_t onde = 0;
    uint64_t era = 0;
    bool fazer(uintptr_t ctx, uintptr_t meu, uintptr_t outro) {
        const uintptr_t f = funcao_do_programa(ctx);
        if (!f) return false;
        auto tentar = [&](uintptr_t a) {
            uint64_t v = 0;
            if (!ler(a, v) || v != meu || !seh_gravar(a, outro)) return false;
            if (seh_programa(f, ctx) == outro) { onde = a; era = v; return true; }
            seh_gravar(a, v);
            return false;
        };
        static int d1 = -1, d2 = -1;
        auto parte = [&](int off) -> uintptr_t {
            uintptr_t p = 0;
            uint8_t x[0x100];
            if (!ler(ctx + off, p) || p < 0x10000 || p == ctx || p == meu || !ler(p, x, sizeof x) || parece_programa(p)) return 0;
            return p;
        };
        if (d1 >= 0) {
            const uintptr_t p = d2 < 0 ? ctx + d1 : parte(d1);
            if (p && tentar(d2 < 0 ? p : p + d2)) return true;
        }
        auto olhar = [&](int off) {
            const uintptr_t p = parte(off);
            if (p) for (int k = 0; k < 0x100; k += 8) if (tentar(p + k)) { d1 = off; d2 = k; return true; }
            return false;
        };
        if (olhar(0x48)) return true;
        for (int off = 8; off < 0x100; off += 8) if (off != 0x48 && olhar(off)) return true;
        for (int off = 8; off < 0x400; off += 8) if (tentar(ctx + off)) { d1 = off; d2 = -1; return true; }
        return false;
    }
    ~Emprestimo() { if (onde) seh_gravar(onde, era); }
};

struct Pedido {
    std::string id;
    uint64_t modelo = 0;
    float x = 0, y = 0, z = 0, r = 0;
    uint64_t marcas = 0x10100;
    int fase = 0;                  // 0 modelo, 1 pedir, 2 trabalhando, 3 esperando o dono confirmar
    double t = 0, prazo = 0;
    uint64_t pino[4]{};
    uint32_t forte = 0;
    Ref carro;
    bool largado = false;          // ninguem mais quer: apagar quando chegar
    bool confirmado = false;       // o script que pediu ja e o dono
};
std::vector<Pedido> g_pedidos;
std::vector<Pedido> g_novos;       // chegaram por aviso, talvez no meio do passo: entram na fila no quadro seguinte

bool existe(const Ref& h) { Chamada c; return h.tem() && c.r(h).ir(cmd::EXISTE) && c.sim(); }
void apagar(Ref h) {
    if (!existe(h)) return;
    Chamada().r(h).u(1).u(1).ir(cmd::DE_MISSAO);
    uint64_t v[2] = {h.a, h.b};
    Chamada().u(reinterpret_cast<uint64_t>(v)).ir(cmd::APAGAR_CARRO);
}
void responder(const Pedido& p, bool ok, const char* motivo) {
    char b[320];
    if (ok) std::snprintf(b, sizeof b, "{\"id\":\"%s\",\"ok\":true,\"a\":\"%016llX\",\"b\":\"%016llX\"}", p.id.c_str(), static_cast<unsigned long long>(p.carro.a), static_cast<unsigned long long>(p.carro.b));
    else std::snprintf(b, sizeof b, "{\"id\":\"%s\",\"ok\":false,\"motivo\":\"%s\"}", p.id.c_str(), motivo);
    avisar("leonida:motor:pronto", b);
}
// devolve nullptr se deu certo, ou o motivo (motivos que comecam com '~' passam sozinhos: tentar de novo)
const char* pedir_ao_jogo(Pedido& p) {
    const uintptr_t ctx = contexto();
    const uintptr_t meu = programa_atual(ctx);
    if (!meu) return "~sem programa";
    uint32_t tipo = numero_do_tipo(meu);
    Emprestimo emp;
    if (!tipo) {
        const uintptr_t outro = quem_empresta(meu);
        tipo = outro ? numero_do_tipo(outro) : 0;
        if (!tipo) return "tipo do carro nao encontrado";
        if (!emp.fazer(ctx, meu, outro)) return "emprestimo recusado";
    }
    Chamada c;
    c.u(p.modelo).u(0).u(0).u(0xFFFFFFFF00000000ull).v3(p.x, p.y, p.z).f(p.r).u(p.marcas).u(0).u(0).u(0xBF80000000000000ull).u(0).u(0).u(tipo);
    if (!c.ir(cmd::CRIAR_CARRO)) return "o jogo nao aceitou o comando";
    const uintptr_t tarefa = static_cast<uintptr_t>(c.c.returns[0]);
    uint8_t x[0x40];
    if (tarefa < 0x10000 || !ler(tarefa, x, sizeof x)) return "sem tarefa";
    std::memset(p.pino, 0, sizeof p.pino);
    if (!seh_pino(g_base + R_PRENDER, p.pino, tarefa)) return "nao prendeu a tarefa";
    p.forte = static_cast<uint32_t>(p.pino[0]);
    return p.forte ? nullptr : "pino vazio";
}
// 0 = ainda trabalhando, 1 = pronto, -1 = o jogo recusou
int olhar_tarefa(Pedido& p) {
    const uintptr_t b = bloco_da_linha();
    uintptr_t heap = 0, regs = 0;
    uint32_t passo = 0;
    uint64_t alvo = 0, q[8]{};
    if (!b || !ler(b + 0x1470, heap) || heap < 0x10000 || !ler(heap + 0x1610, regs) || regs < 0x10000 || !ler(heap + 0x161C, passo) || passo < 8 || passo > 0x1000) return 0;
    if (!ler(regs + static_cast<uintptr_t>((p.forte >> 4) & 0xFFFFFF) * passo, alvo)) return 0;
    alvo &= 0x00FFFFFFFFFFFFFFull;
    if (alvo < 0x10000 || !ler(alvo, q, sizeof q)) return 0;
    const uint32_t estado = static_cast<uint32_t>((q[2] >> 16) & 0xFF);
    if (estado < 5) return 0;
    if (!seh_pino(g_base + R_SOLTAR, p.pino, 0)) return 0;
    std::memset(p.pino, 0, sizeof p.pino);
    p.forte = 0;
    p.carro = {q[5], q[6]};
    if (estado == 5 && q[4] == 0 && p.carro.tem()) return 1;
    AVISO("o jogo recusou um carro (estado %u, motivo %llX)", estado, static_cast<unsigned long long>(q[4]));
    return -1;
}
void passo_carros() {
    bool pediu = false;
    if (!g_novos.empty()) { g_pedidos.insert(g_pedidos.end(), g_novos.begin(), g_novos.end()); g_novos.clear(); }
    for (size_t i = 0; i < g_pedidos.size();) {
        Pedido& p = g_pedidos[i];
        bool fim = false;
        if (p.fase == 0) {
            Chamada c;
            c.u(p.modelo).ir(cmd::TEM_MODELO);
            if (c.sim()) p.fase = 1;
            else if (p.largado || g_agora > p.prazo) { if (!p.largado) responder(p, false, "o modelo nao chegou"); fim = true; }
        }
        if (!fim && p.fase == 1 && !pediu) {
            pediu = true;                     // um por quadro
            const char* e = p.largado ? "largado" : pedir_ao_jogo(p);
            if (!e) { p.fase = 2; p.t = g_agora; }
            else if (e[0] != '~' || g_agora > p.prazo) { if (!p.largado) { responder(p, false, e[0] == '~' ? e + 1 : e); AVISO("carro nao criado: %s", e); } fim = true; }
        } else if (!fim && p.fase == 2) {
            const int r = olhar_tarefa(p);
            if (r != 0) {
                Chamada().u(p.modelo).ir(cmd::LARGAR_MODELO);
                if (r < 0) { if (!p.largado) responder(p, false, "o jogo recusou"); fim = true; }
                else if (p.largado) { apagar(p.carro); fim = true; }
                else {
                    Chamada().r(p.carro).u(1).u(1).ir(cmd::DE_MISSAO);
                    p.fase = 3;
                    p.t = g_agora;
                    responder(p, true, "");
                    fim = p.confirmado;
                }
            } else if (!p.largado && g_agora - p.t > 20) { responder(p, false, "demorou demais"); p.largado = true; }
        } else if (!fim && p.fase == 3) {
            if (p.confirmado) fim = true;
            else if (g_agora - p.t > 2) { apagar(p.carro); fim = true; } // o script que pediu nao existe mais
        }
        if (fim) g_pedidos.erase(g_pedidos.begin() + static_cast<ptrdiff_t>(i)); else ++i;
    }
}

// ------------------------------------------------------------------------------------------------ volante
// O WheelBridge le o volante (qualquer marca), cuida da calibracao e da forca, e mostra um controle virtual chamado
// "Wheel Bridge". O launcher le so um controle por vez; aqui os dois viram um.
struct Sdl {
    uint32_t* (*GetGamepads)(int*) = nullptr;
    const char* (*GetGamepadNameForID)(uint32_t) = nullptr;
    void* (*OpenGamepad)(uint32_t) = nullptr;
    void (*CloseGamepad)(void*) = nullptr;
    bool (*GamepadConnected)(void*) = nullptr;
    void (*free)(void*) = nullptr;
    int16_t (*Axis)(void*, int) = nullptr;       // os de verdade, mesmo depois da troca
    bool (*Button)(void*, int) = nullptr;
    void** onde_eixo = nullptr;                  // casas da tabela de saltos do proprio SDL3.dll
    void** onde_botao = nullptr;
    bool ok = false;
} S;
std::atomic<void*> g_volante{nullptr};           // o controle "Wheel Bridge" aberto
std::atomic<void*> g_outro{nullptr};             // o controle que o launcher le
std::atomic<bool> g_botoes{false};               // juntar os botoes
std::atomic<int> g_eixos{0};                     // 0 nada, 1 pedais, 2 pedais e direcao (aviao, helicoptero)
std::atomic<bool> g_ligado{false};               // a troca esta feita
bool g_volante_ligado = true;                    // LeonidaMotor.ini
float g_sensib = 1.0f;

struct Teste { bool ligado = false; float lado = 0, gas = 0, freio = 0; double ate = 0; uint32_t botoes = 0; };
Teste g_teste;                                   // para os testes do mod, sem volante na mao
std::atomic<uint32_t> g_teste_botoes{0};

int16_t eixo_do_volante(void* w, int a) {
    if (g_teste.ligado) {
        const float v = a == 0 ? g_teste.lado : a == 5 ? g_teste.gas : a == 4 ? g_teste.freio : 0;
        return static_cast<int16_t>(std::lround(std::clamp(v, -1.0f, 1.0f) * 32767));
    }
    return w ? S.Axis(w, a) : int16_t(0);
}
int16_t troca_eixo(void* g, int a) {
    const int16_t v = S.Axis(g, a);
    void* w = g_volante.load(std::memory_order_acquire);
    if (g == w) return v;
    g_outro.store(g, std::memory_order_relaxed);
    const int m = g_eixos.load(std::memory_order_relaxed);
    if (m == 0 || (!w && !g_teste.ligado)) return v;
    if (a == 4 || a == 5 || (a == 0 && m == 2)) {
        const int16_t k = eixo_do_volante(w, a);
        return std::abs(static_cast<int>(k)) > std::abs(static_cast<int>(v)) ? k : v;
    }
    return v;
}
bool troca_botao(void* g, int b) {
    if (S.Button(g, b)) return true;
    void* w = g_volante.load(std::memory_order_acquire);
    if (g == w || !g_botoes.load(std::memory_order_relaxed)) return false;
    if (b >= 0 && b < 32 && (g_teste_botoes.load(std::memory_order_relaxed) >> b & 1)) return true;
    return w && S.Button(w, b);
}
// A funcao exportada do SDL3.dll so salta por uma tabela dele ("48 FF 25" ou "FF 25"): devolve a casa da tabela.
void** casa(HMODULE m, const char* nome) {
    const auto f = reinterpret_cast<uintptr_t>(GetProcAddress(m, nome));
    uint8_t b[7]{};
    if (!f || !ler(f, b, 7)) return nullptr;
    int32_t d;
    uintptr_t a = 0;
    if (b[0] == 0x48 && b[1] == 0xFF && b[2] == 0x25) { std::memcpy(&d, b + 3, 4); a = f + 7 + d; }
    else if (b[0] == 0xFF && b[1] == 0x25) { std::memcpy(&d, b + 2, 4); a = f + 6 + d; }
    else return nullptr;
    const auto ini = reinterpret_cast<uintptr_t>(m);
    MEMORY_BASIC_INFORMATION mb{};
    uintptr_t v = 0;
    if (a <= ini || !ler(a, v) || !executavel(v) || !VirtualQuery(reinterpret_cast<void*>(a), &mb, sizeof mb)) return nullptr;
    return (mb.Protect & (PAGE_READWRITE | PAGE_WRITECOPY | PAGE_EXECUTE_READWRITE)) ? reinterpret_cast<void**>(a) : nullptr;
}
bool achar_sdl() {
    if (S.ok) return true;
    HMODULE m = GetModuleHandleW(L"SDL3.dll");
    if (!m) return false;
    auto g = [&](auto& f, const char* n) { f = reinterpret_cast<std::remove_reference_t<decltype(f)>>(GetProcAddress(m, n)); return f != nullptr; };
    if (!g(S.GetGamepads, "SDL_GetGamepads") || !g(S.GetGamepadNameForID, "SDL_GetGamepadNameForID") || !g(S.OpenGamepad, "SDL_OpenGamepad") ||
        !g(S.CloseGamepad, "SDL_CloseGamepad") || !g(S.GamepadConnected, "SDL_GamepadConnected") || !g(S.free, "SDL_free")) return false;
    int n = 0;
    if (uint32_t* l = S.GetGamepads(&n)) S.free(l);   // a primeira chamada arruma a tabela do SDL
    S.onde_eixo = casa(m, "SDL_GetGamepadAxis");
    S.onde_botao = casa(m, "SDL_GetGamepadButton");
    if (!S.onde_eixo || !S.onde_botao) return false;
    S.Axis = reinterpret_cast<int16_t (*)(void*, int)>(*S.onde_eixo);
    S.Button = reinterpret_cast<bool (*)(void*, int)>(*S.onde_botao);
    return S.ok = true;
}
void trocar(bool sim) {
    if (!S.ok || g_ligado.load() == sim) return;
    if (sim) {
        InterlockedExchangePointer(S.onde_eixo, reinterpret_cast<void*>(&troca_eixo));
        InterlockedExchangePointer(S.onde_botao, reinterpret_cast<void*>(&troca_botao));
    } else {
        InterlockedCompareExchangePointer(S.onde_eixo, reinterpret_cast<void*>(S.Axis), reinterpret_cast<void*>(&troca_eixo));
        InterlockedCompareExchangePointer(S.onde_botao, reinterpret_cast<void*>(S.Button), reinterpret_cast<void*>(&troca_botao));
    }
    g_ligado.store(sim);
}
void procurar_volante() {
    static double prox = 0;
    void* w = g_volante.load();
    if (w && S.GamepadConnected(w)) return;
    if (g_agora < prox) return;
    prox = g_agora + 1.0;
    if (!achar_sdl()) return;
    if (w) { g_volante.store(nullptr); LOG("volante desligado"); Sleep(0); S.CloseGamepad(w); }
    int n = 0;
    uint32_t* l = S.GetGamepads(&n);
    for (int i = 0; l && i < n; ++i) {
        const char* nome = S.GetGamepadNameForID(l[i]);
        if (!nome || std::strncmp(nome, "Wheel Bridge", 12) != 0) continue;
        if (void* p = S.OpenGamepad(l[i])) {
            g_volante.store(p, std::memory_order_release);
            trocar(true);
            LOG("volante encontrado: os botoes dele valem junto com os do controle, e a direcao vai direto para o carro");
            break;
        }
    }
    if (l) S.free(l);
}

struct Direcao {
    Ref carro;
    int tipo = 0;                  // 0 rodas (carro, moto, barco), 1 voa, 2 trilho
    float lado_antes = 0, lado_ref = 0;
    double volante_em = -100, controle_em = -100;
    bool mandando = false, pedal_antes = false, re_armada = true;
    double avisado = -100;
} D;
void entrada(const Ref& v, uint32_t k, float x) { Chamada().r(v).u(k).f(x).u(0).ir(cmd::ENTRADA); }
constexpr uint32_t K_LADO = 0x74D5E091, K_GAS = 0xEA0151DC, K_FREIO = 0x0E83633C;

void passo_volante() {
    if (g_teste.ligado && g_agora > g_teste.ate) { g_teste.ligado = false; g_teste_botoes.store(0); }
    procurar_volante();
    void* w = g_volante.load();
    if (g_teste.ligado && !S.ok && achar_sdl()) trocar(true);
    if (g_teste.ligado && S.ok) trocar(true);
    const bool tem = (w || g_teste.ligado) && g_volante_ligado;
    g_botoes.store(tem, std::memory_order_relaxed);
    if (!tem) { g_eixos.store(0); D.mandando = false; return; }

    Chamada eu, em;
    if (!eu.ir(cmd::EU) || !eu.ref().tem()) { g_eixos.store(0); return; }
    const Ref ped = eu.ref();
    em.r(ped).u(0).u(0).u(0).ir(cmd::EM_CARRO);
    Ref carro;
    if (em.sim()) {
        Chamada c, b;
        c.r(ped).u(0).ir(cmd::MEU_CARRO);
        carro = c.ref();
        if (carro.tem()) { b.r(carro).u(static_cast<uint32_t>(-1)).ir(cmd::BANCO); if (!(b.ref() == ped)) carro = {}; }
    }
    if (!carro.tem()) { g_eixos.store(0); D.carro = {}; D.mandando = false; return; }
    if (!(carro == D.carro)) {
        D.carro = carro;
        Chamada m, a, h, t;
        m.r(carro).ir(cmd::MODELO);
        const uint64_t mod = m.c.returns[0];
        a.u(mod).ir(cmd::AVIAO); h.u(mod).ir(cmd::HELI); t.u(mod).ir(cmd::TREM);
        D.tipo = a.sim() || h.sim() ? 1 : t.sim() ? 2 : 0;
        D.re_armada = true;
        D.pedal_antes = false;
    }
    const float lado = eixo_do_volante(w, 0) / 32767.0f;
    const float gas = std::max(0, static_cast<int>(eixo_do_volante(w, 5))) / 32767.0f;
    const float freio = std::max(0, static_cast<int>(eixo_do_volante(w, 4))) / 32767.0f;

    // quem mexeu por ultimo dirige: o volante ou a alavanca do controle
    if (std::fabs(lado - D.lado_ref) > 0.012f || gas > 0.04f || freio > 0.04f) { D.volante_em = g_agora; D.lado_ref = lado; }
    void* o = g_outro.load(std::memory_order_relaxed);
    if (o && o != w && !g_teste.ligado) {
        const float x = std::fabs(S.Axis(o, 0) / 32767.0f), g1 = S.Axis(o, 5) / 32767.0f, g2 = S.Axis(o, 4) / 32767.0f;
        if (x > 0.35f || g1 > 0.15f || g2 > 0.15f) D.controle_em = g_agora;
    }
    const bool parado = lado == 0.0f && gas == 0.0f && freio == 0.0f;   // o WheelBridge zera tudo quando esta pausado
    const bool volante = !parado && (D.volante_em > D.controle_em || g_agora - D.controle_em > 6.0) && D.volante_em > -50;
    int32_t menu = 0;
    H->is_menu_open(H->ctx, &menu);
    if (!volante || menu || D.tipo == 2) { g_eixos.store(volante && !menu ? 1 : 0); D.mandando = false; return; }
    if (D.tipo == 1) { g_eixos.store(2); D.mandando = false; return; }

    float v[3]{}, frente = 0;
    Chamada cv, cr;
    if (cv.r(carro).u(0).ir(cmd::VELOCIDADE) && cr.r(carro).ir(cmd::RUMO)) {
        cv.tres(v);
        const float r = cr.num();
        frente = -std::sin(r) * v[0] + std::cos(r) * v[1];
    }
    // parou freando e continua com o pe no freio: fica parado, como um carro. Soltar e pisar de novo da a re.
    const bool pedal = freio > 0.03f;
    if (pedal && !D.pedal_antes) D.re_armada = frente < 0.8f;
    if (frente > 1.5f) D.re_armada = false;
    D.pedal_antes = pedal;
    float mg = gas > 0.01f ? gas : 0, mf = freio > 0.01f ? freio : 0;
    if (mg == 0 && mf > 0 && D.re_armada && frente < 0.8f) { mg = -mf; mf = 0; }
    else if (mg > 0 && mf == 0 && frente < -0.8f) { mf = mg; mg = 0; }
    entrada(carro, K_LADO, std::clamp(-lado * g_sensib, -1.0f, 1.0f));
    entrada(carro, K_GAS, mg);
    entrada(carro, K_FREIO, mf);
    // os pedais tambem entram no controle, para o jogo ligar o motor e fazer o resto que faz ao acelerar
    g_eixos.store(1);
    if (!D.mandando && g_agora - D.avisado > 60) { D.avisado = g_agora; LOG("dirigindo com o volante"); }
    D.mandando = true;
}

// ------------------------------------------------------------------------------------------------ conversa com os scripts
void ao_pedir(void*, vise_sv, vise_sv json) {
    try {
        const std::string s(json.data ? json.data : "", json.len);
        Pedido p;
        std::string m;
        double x, y, z, r = 0, k;
        if (!jtexto(s, "id", p.id) || p.id.empty() || p.id.size() > 60 || !jtexto(s, "modelo", m) || !jnum(s, "x", x) || !jnum(s, "y", y) || !jnum(s, "z", z)) return;
        jnum(s, "r", r);
        p.modelo = std::strtoull(m.c_str(), nullptr, 16);
        p.x = static_cast<float>(x); p.y = static_cast<float>(y); p.z = static_cast<float>(z); p.r = static_cast<float>(r);
        if (jnum(s, "marcas", k)) p.marcas = static_cast<uint64_t>(k);
        if (!g_carros || !p.modelo || g_pedidos.size() + g_novos.size() >= 24) { responder(p, false, g_carros ? "fila cheia" : "versao do jogo desconhecida"); return; }
        Chamada().u(p.modelo).u(0).ir(cmd::PEDIR_MODELO);
        p.prazo = g_agora + 10;
        g_novos.push_back(p);
    } catch (...) {}
}
void ao_confirmar(void*, vise_sv, vise_sv json) {
    try {
        std::string id;
        if (!jtexto(std::string(json.data ? json.data : "", json.len), "id", id)) return;
        for (Pedido& p : g_pedidos) if (p.fase == 3 && p.id == id) p.confirmado = true;
    } catch (...) {}
}
void ao_largar(void*, vise_sv, vise_sv json) {   // o script que pediu esta saindo: {"de":"Nome"}
    try {
        std::string de;
        if (!jtexto(std::string(json.data ? json.data : "", json.len), "de", de) || de.empty()) return;
        for (std::vector<Pedido>* l : {&g_pedidos, &g_novos})
            for (Pedido& p : *l) if (p.id.compare(0, de.size() + 1, de + ":") == 0) p.largado = true;
    } catch (...) {}
}
void ao_ola(void*, vise_sv, vise_sv) {
    char b[160];
    std::snprintf(b, sizeof b, "{\"versao\":\"" VERSAO "\",\"carros\":%s,\"volante\":%s}", g_carros ? "true" : "false", g_volante.load() ? "true" : "false");
    avisar("leonida:motor:aqui", b);
}
void ao_testar(void*, vise_sv, vise_sv json) {   // {"lado":..,"gas":..,"freio":..,"botoes":..,"seg":..}
    try {
        const std::string s(json.data ? json.data : "", json.len);
        double v = 0, seg = 0;
        Teste t;
        if (jnum(s, "lado", v)) t.lado = static_cast<float>(v);
        if (jnum(s, "gas", v)) t.gas = static_cast<float>(v);
        if (jnum(s, "freio", v)) t.freio = static_cast<float>(v);
        if (jnum(s, "botoes", v)) t.botoes = static_cast<uint32_t>(v);
        jnum(s, "seg", seg);
        t.ligado = seg > 0;
        t.ate = g_agora + std::min(seg, 30.0);
        g_teste = t;
        g_teste_botoes.store(t.ligado ? t.botoes : 0);
    } catch (...) {}
}

vise_handle g_tick{}, g_ev[6]{};
bool g_falhou = false;
void um_quadro() {
    try { passo_carros(); passo_volante(); } catch (...) { g_falhou = true; }
}
bool seh_quadro() {
    __try { um_quadro(); return true; } __except (EXCEPTION_EXECUTE_HANDLER) { return false; }
}
void ao_passar(void*, double dt) {
    g_agora += dt > 0 && dt < 1 ? dt : 0.016;
    if (g_falhou) return;
    if (!seh_quadro()) { g_falhou = true; g_botoes.store(false); g_eixos.store(0); AVISO("deu erro e foi desligado; o jogo segue normal"); }
}

bool ligar(const vise_host* host, bool por_conta) {
    if (!host || host->abi_major != 1 || host->abi_minor < 3 || host->size < offsetof(vise_host, emit_event) + 8) return false;
    H = host;
    try { ligar_dados(); } catch (...) {}            // antes dos scripts, que leem os dados ao carregar
    vise_target_image im{};
    im.size = sizeof im;
    if (H->target_image(H->ctx, &im) == 0 && im.base_address) {
        g_base = static_cast<uintptr_t>(im.base_address);
        const std::string b(im.build.data ? im.build.data : "", im.build.len);
        g_carros = b.find("1.0.2.1") != std::string::npos && executavel(g_base + R_PRENDER) && executavel(g_base + R_SOLTAR);
        LOG("versao " VERSAO " | jogo %s (%08X, %llX) | carros com dono: %s", b.c_str(), im.coff_timestamp, static_cast<unsigned long long>(im.image_size), g_carros ? "sim" : "nao");
    } else AVISO("jogo nao reconhecido: so o volante funciona");
    wchar_t ini[MAX_PATH]{};
    GetModuleFileNameW(g_eu, ini, MAX_PATH - 8);
    if (wchar_t* p = wcsrchr(ini, L'\\')) { wcscpy_s(p + 1, ini + MAX_PATH - (p + 1), L"LeonidaMotor.ini"); }
    g_volante_ligado = GetPrivateProfileIntW(L"Volante", L"Ligado", 1, ini) != 0;
    wchar_t t[32]{};
    GetPrivateProfileStringW(L"Volante", L"Sensibilidade", L"1.0", t, 32, ini);
    const double s = _wtof(t);
    g_sensib = s >= 0.3 && s <= 4 ? static_cast<float>(s) : 1.0f;
    if (por_conta && H->register_tick(H->ctx, &ao_passar, nullptr, &g_tick) != 0) return false;
    H->subscribe_event(H->ctx, sv("leonida:motor:pedir"), &ao_pedir, nullptr, &g_ev[0]);
    H->subscribe_event(H->ctx, sv("leonida:motor:recebi"), &ao_confirmar, nullptr, &g_ev[1]);
    H->subscribe_event(H->ctx, sv("leonida:motor:largar"), &ao_largar, nullptr, &g_ev[2]);
    H->subscribe_event(H->ctx, sv("leonida:motor:ola"), &ao_ola, nullptr, &g_ev[3]);
    H->subscribe_event(H->ctx, sv("leonida:motor:testar"), &ao_testar, nullptr, &g_ev[4]);
    return true;
}
void desligar() {
    if (!H) return;
    desligar_dados();
    g_botoes.store(false);
    g_eixos.store(0);
    trocar(false);
    Sleep(60);                                   // deixa terminar quem estava lendo o controle
    if (void* w = g_volante.exchange(nullptr)) S.CloseGamepad(w);
    for (vise_handle& e : g_ev) if (e.id) { H->unsubscribe_event(H->ctx, e); e = {}; }
    if (g_tick.id) { H->unregister_tick(H->ctx, g_tick); g_tick = {}; }
    H = nullptr;
}
} // namespace

BOOL APIENTRY DllMain(HMODULE m, DWORD motivo, LPVOID) {
    if (motivo == DLL_PROCESS_ATTACH) { g_eu = m; DisableThreadLibraryCalls(m); }
    return TRUE;
}
extern "C" __declspec(dllexport) int32_t __cdecl vise_plugin_init(const vise_host* host, vise_plugin_info* info) {
    if (!host || !info) return 1;
    info->size = sizeof *info;
    info->abi_major = 1;
    info->abi_minor = 3;
    info->name = sv("Leonida Motor");
    info->version = sv(VERSAO);
    info->author = sv("Leonida Viva");
    return ligar(host, true) ? 0 : 3;
}
extern "C" __declspec(dllexport) void __cdecl vise_plugin_shutdown(const vise_host*) { desligar(); }
// so para o carregador de testes (motor/teste/carregador.cpp)
extern "C" __declspec(dllexport) int32_t __cdecl motor_ligar(const vise_host* host) { return ligar(host, false) ? 0 : 3; }
extern "C" __declspec(dllexport) void __cdecl motor_passo(double dt) { ao_passar(nullptr, dt); }
extern "C" __declspec(dllexport) void __cdecl motor_desligar() { desligar(); }
