/* The sum of a binary's bytes as a NIF, and as a long one ("dirty"). */
#include <erl_nif.h>

static ERL_NIF_TERM sum(ErlNifEnv *env, int argc, const ERL_NIF_TERM argv[])
{
    ErlNifBinary bytes;
    ErlNifUInt64 total = 0;
    (void)argc;
    if (!enif_inspect_binary(env, argv[0], &bytes))
        return enif_make_badarg(env);
    for (size_t i = 0; i < bytes.size; i++)
        total += bytes.data[i];
    return enif_make_uint64(env, total);
}

static ErlNifFunc functions[] = {
    {"sum", 1, sum, 0},
    {"long_sum", 1, sum, ERL_NIF_DIRTY_JOB_CPU_BOUND}
};

ERL_NIF_INIT(native, functions, NULL, NULL, NULL, NULL)
