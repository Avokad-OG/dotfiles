-- noice.nvim: disable the LSP signature-help popup.
--
-- noice overrides `vim.lsp.buf.signature_help` and auto-opens the *documented*
-- signature (signature + docs) when you type a trigger character (`(`/`,`) —
-- this is the bottom floating documentation panel that kept appearing.
--
-- Signature help is instead provided by lsp_signature.nvim (the overload-list
-- float). We only disable noice's signature feature; hover/messages stay intact.
return {
  {
    "folke/noice.nvim",
    init = function()
      -- Noice builds the per-parameter docs by inlining Format.format_markdown()
      -- into one markdown list item per parameter, but that wraps plaintext
      -- docs in ``` fences, so the fence markers leak into the signature popup.
      -- LSP servers (e.g. marksman) send parameter docs as plaintext; treat them
      -- as markdown so they render inline as prose. Remove this workaround if
      -- noice stops fencing plaintext when inlining it.
      require("lazyvim.util").on_load("noice.nvim", function()
        local signature = require("noice.lsp.signature")
        local on_signature = signature.on_signature
        signature.on_signature = function(err, result, ctx, config)
          for _, sig in ipairs((result and result.signatures) or {}) do
            for _, param in ipairs(sig.parameters or {}) do
              local doc = param.documentation
              if type(doc) == "table" and doc.kind == "plaintext" then
                doc.kind = "markdown"
              end
            end
          end
          return on_signature(err, result, ctx, config)
        end
      end)
    end,
    opts = {
      lsp = {
        signature = {
          enabled = true,
        },
      },
    },
  },
}
