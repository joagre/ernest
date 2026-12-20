%% Report §11.5, Appendix I: the error codes, one of which each diagnostic
%% has, in the appendix's order; ern_error_code_tests holds the list to the
%% appendix, each code a place of the toolchain's source names to it, and
%% each diagnostic the toolchain's Erlang makes to give one.
-module(ern_error_code).

-export([all/0]).

-export_type([code/0]).

%% A diagnostic's error code, one of all/0's: the type of the #diagnostic{}
%% record's code field and of each spec's code. Dialyzer reads a union of
%% more than 13 atoms as any atom, so a union of the codes would refuse
%% nothing, and the type names a code without listing them; a diagnostic
%% made without one is ern_error_code_tests' to find.
-type code() :: atom().

-spec all() -> [code()].
all() ->
    ['control-character', 'illegal-character', 'invalid-utf8', 'detached-doc-block',
     'trailing-doc-comment', 'unclosed-delimiter', 'name-too-long', 'reserved-word',
     'digit-outside-base', 'empty-base-prefix', 'empty-character', 'float-too-large', 'hole-type',
     'letter-after-number', 'line-break-in-literal', 'malformed-hole', 'malformed-unicode-escape',
     'misplaced-underscore', 'multi-character-literal', 'non-scalar-escape', 'unknown-escape',
     'uppercase-base-prefix', 'constructor-named-as-type', 'one-component-tuple',
     'second-receiving', 'derived-and-declared', 'derives-both', 'derives-without-constructors',
     'duplicate-declaration', 'inconsistent-field-type', 'partial-field',
     'several-positional-fields', 'underivable-member', 'unknown-derivation', 'unknown-field',
     'infinite-type', 'nonuniform-recursion', 'rigid-type-variable', 'type-argument-count',
     'type-mismatch', 'unbound-type-variable', 'ungeneralized-type-variable', 'missing-member',
     'no-equality', 'crossing-type-variable', 'node-bound-value', 'uncalled-primitive',
     'unseen-captures', 'alias-member', 'alias-namespace', 'recursive-alias',
     'unused-alias-parameter', 'duplicate-use', 'exposed-private-type',
     'member-of-undeclared-type', 'overqualified-name', 'prelude-as-name', 'prelude-namespace',
     'private-name', 'toolchain-namespace', 'unknown-module', 'unknown-name', 'use-of-declaration',
     'use-shortens-nothing', 'duplicate-variable',
     'abstract-constructor', 'abstract-fields', 'abstract-hides-nothing', 'non-abstract-equality',
     'private-abstract-type', 'arrow-result-type', 'invalid-member', 'let-member', 'local-member',
     'multiple-clauses', 'named-member', 'refutable-parameter', 'unused-receiving',
     'bind-outside-block', 'refutable-let', 'ungeneralized-let', 'duplicate-mark',
     'foreign-without-result', 'misplaced-equality-mark', 'process-only-mark', 'member-signature',
     'undefined-operator', 'undetermined-type', 'duplicate-requirement',
     'effect-variable-requirement', 'field-of-type-variable', 'lambda-requirement', 'member-misfit',
     'requirement-in-let', 'undeclared-requirement', 'unknown-requirement-variable',
     'unnameable-requirement', 'reserved-word-operand', 'argument-count', 'never-returns',
     'not-a-function', 'discarded-value', 'empty-block', 'local-function-shadows',
     'missing-block-value', 'used-before-let', 'not-either-or-option', 'duplicate-field',
     'empty-parentheses', 'empty-update', 'fieldless-path', 'fill-lacks-field', 'misplaced-path',
     'missing-field', 'named-fields', 'no-fields', 'one-positional-field', 'overlapping-paths',
     'piped-construction', 'several-constructors', 'missing-else', 'non-exhaustive-match',
     'unreachable-clause', 'mismatched-alternatives', 'nested-or', 'pattern-hole',
     'wildcard-expression', 'complex-segment-pattern', 'conflicting-specifiers',
     'float-segment-size', 'literal-overflows-segment', 'misplaced-specifier',
     'rest-segment-not-last', 'size-before-binding', 'unaligned-bitstring', 'uncomputable-size',
     'unit-specifier', 'unknown-specifier', 'no-mailbox', 'wrong-mailbox', 'after-only-receive',
     'misplaced-after', 'receive-guard-call', 'receive-guard-operand', 'receive-guard-order',
     'cannot-receive', 'implementation-arity', 'implementation-names-unit',
     'malformed-implementation', 'cyclic-initializer', 'host-name-too-long',
     'let-beside-declaration', 'unsettled-binding', 'shallow-heading', 'unexpected-token',
     'type-not-known-whole', 'running-mailbox-variable', 'running-non-declaration',
     'running-result-type'].
