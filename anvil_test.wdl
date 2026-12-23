version 1.0

workflow anvil_test {
    input {
        String project_id
        String workspace_name
        String workspace_namespace
    }

    call test {
        input: project_id = project_id,
               workspace_name = workspace_name,
               workspace_namespace = workspace_namespace
    }

    output {
        File tables = test.tables
    }
}


task test {
    input {
        String project_id
        String workspace_name
        String workspace_namespace
    }

    command <<<
        export GOOGLE_PROJECT=~{project_id}
        export GCLOUD_SDK_PATH=/usr
        which gcloud
        R << RSCRIPT
            library(AnVIL)
            library(AnVILGCP)
            tables <- avtables(namespace='~{workspace_namespace}', name='~{workspace_name}')
            readr::write_tsv(tables, "tables.txt")
        RSCRIPT
    >>>

    output {
        File tables = "tables.txt"
    }

    runtime {
        docker: "us-docker.pkg.dev/primed-cc/anvil-util-workflows/anvil-util-workflows:0.9.0"
    }
}
